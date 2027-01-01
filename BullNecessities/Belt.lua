-- The Toolbelt: what the books from Ebonhold's shop can do. The vendor sells and repairs from anywhere, Scavenger's Eye loots the corpses around
-- you, and the anvil teaches you the affix of a piece of gear. Ebonhold's own addon talks to the server, this only sets its switches, so both
-- windows always show the same.

local _, BN = ...

local floor = math.floor
local format, gsub, match = string.format, string.gsub, string.match

local PATIENCE = 6                      -- seconds for the server to answer
local BREATH = 0.6                      -- seconds between two things at the anvil
local BANK = 30                         -- seconds for the gold to come out of the Warband bank

local Belt = {}

BN.Belt = Belt

local function Service()
  local service = BN.Part("ToolbeltService")

  return type(service) == "table" and type(service.GetState) == "function" and service or nil
end

local function State()
  local service = Service()
  local state = service and BN.Call(service.GetState)

  return type(state) == "table" and state.received and state or nil
end

-- has the server said what this character owns?
function Belt.Ready()
  return State() ~= nil
end

function Belt.Ask()
  local service = Service()

  if service then
    BN.Call(service.Request)
  end
end

function Belt.Owns(what)
  return BN.Owns(what) == true
end

-- The tools: { its name there, words, icon, what it does, run }
Belt.TOOLS = {
  { "bank", "Bank", "INV_Box_02", "Opens your bank right here." },
  { "guildBank", "Guild bank", "INV_Misc_Key_04", "Opens the bank of your guild right here." },
  { "mail", "Mailbox", "INV_Letter_15", "Opens your mailbox right here." },
  { "auction", "Auctions", "INV_Misc_Coin_02", "Opens the auction house right here." },
  { "callboard", "Call board", "INV_Misc_Note_02", "Opens the call board right here." },
  { "anvil", "Anvil", "Trade_Engraving", "Opens the Enchanted Anvil right here: learn affixes, put them on gear, and make legendaries stronger." },
  { "forge", "Forge", "Trade_BlackSmithing", "Puts a forge and an anvil next to you for five minutes." },
  { "vendor", "Merchant", "INV_Misc_Bag_07_Green", "Opens a merchant right here: buy, sell by hand, buy back, repair." },
}

local OPENS = { bank = "OpenBank", guildBank = "OpenGuildBank", mail = "OpenMailbox", auction = "OpenAuctionHouse", forge = "PlaceForge", vendor = "OpenMerchant" }

-- opens one of them, after a click
function Belt.Use(what)
  local service = Service()

  if not service or not Belt.Owns(what) then
    return false
  elseif what == "callboard" then
    BN.Call(BN.Part("CallboardUI", "Show"))
  elseif what == "anvil" then
    -- the click was for Ebonhold's own one
    BN.Original("anvil")
  else
    BN.Call(service[OPENS[what]])
  end

  return true
end

-- Ebonhold's own switches

local function Options()
  local options = _G.ProjectEbonholdOptionsService

  return type(options) == "table" and type(options.SetSetting) == "function" and options or nil
end

function Belt.Rule(name)
  return BN.Setting(name) and true or false
end

function Belt.SetRule(name, on)
  local options = Options()

  if options then
    BN.Call(options.SetSetting, options, name, on and true or false)
    BN.Changed()
  end
end

-- What gets sold: qualities and kinds of things. An item is sold when both fit. Gray ones don't need a kind.
Belt.QUALITIES = { { "sellQualityPoor", "Gray", 0 }, { "sellQualityCommon", "White", 1 }, { "sellQualityUncommon", "Green", 2 }, { "sellQualityRare", "Blue", 3 } }
Belt.TYPES = { { "sellTypeWeapon", "Weapons" }, { "sellTypeArmor", "Armor" }, { "sellTypeConsumable", "Consumables" }, { "sellTypeTradeGoods", "Trade goods" },
  { "sellTypeRecipe", "Recipes" }, { "sellTypeGem", "Gems" }, { "sellTypeGlyph", "Glyphs" }, { "sellTypeMisc", "Other things" } }
-- { words, tip, the rules that are on }
Belt.PRESETS = {
  { "Only junk", "Gray things, whatever they are. Nothing else.", { "sellQualityPoor" } },
  { "Gear up to green", "Gray things, and white and green weapons and armor.", { "sellQualityPoor", "sellQualityCommon", "sellQualityUncommon", "sellTypeWeapon", "sellTypeArmor" } },
  { "Gear up to blue", "Gray things, and all weapons and armor that aren't epic. Take a look at the list before you sell.", { "sellQualityPoor", "sellQualityCommon", "sellQualityUncommon", "sellQualityRare",
    "sellTypeWeapon", "sellTypeArmor" } },
}

local function AllRules()
  local list = { "sellEverything" }

  for _, group in ipairs({ Belt.QUALITIES, Belt.TYPES }) do
    for _, one in ipairs(group) do
      list[#list + 1] = one[1]
    end
  end

  return list
end

local function Set(names)
  local set = {}

  for _, name in ipairs(names) do
    set[name] = true
  end

  return set
end

function Belt.UsePreset(preset)
  local on = Set(preset[3])

  for _, name in ipairs(AllRules()) do
    Belt.SetRule(name, on[name])
  end
end

function Belt.IsPreset(preset)
  local on = Set(preset[3])

  for _, name in ipairs(AllRules()) do
    if Belt.Rule(name) ~= (on[name] or false) then
      return false
    end
  end

  return true
end

-- The two lists of single things: "never" sold and "always" sold. Ebonhold keeps them, an Alt-click on something in a bag changes them, too.
local LISTS = { never = "neverSell", always = "alwaysSell" }

local function List(which)
  local db = type(_G.ProjectEbonholdDB) == "table" and type(_G.ProjectEbonholdDB.scrap) == "table" and _G.ProjectEbonholdDB.scrap

  return db and type(db[LISTS[which]]) == "table" and db[LISTS[which]] or nil
end

-- the numbers on the list "Never", yours and what has come there by itself, or nil without a list
function Belt.Never()
  return List("never")
end

-- what's on one of them: { { id, name, icon, quality }, ... } by name
function Belt.Listed(which)
  local list = {}

  for id in pairs(List(which) or {}) do
    local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(id)

    list[#list + 1] = { id = id, name = name or "Item " .. tostring(id), quality = quality or 1, icon = icon or GetItemIcon(id) }
  end

  table.sort(list, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  return list
end

-- puts something on one of the lists, which takes it off the other one, or off both: which = nil
function Belt.Put(id, which)
  local was = BN.db.saved[id]

  -- Your own click counts more than what's saved by itself. What it was saved for is remembered, see Belt.KeepSaved.
  BN.db.saved[id] = nil
  BN.db.unsaved[id] = which ~= "never" and (was or Belt.Good()[id] or Belt.Saves(id)) or nil

  if which ~= "never" then
    MooYours.LetGo(id)
  end

  for name in pairs(LISTS) do
    local list = List(name)

    if list then
      list[id] = name == which or nil
    end
  end

  BN.Changed()
end

-- What's always saved, whatever the rules say: Ebonhold's own items, materials that the call board's profession contracts ask for, and gear that's too good for a
-- vendor. Neither the vendor nor auto loot knows single things from kinds, so this keeps the vendor's list "Never" for them, and switches the right kinds on for auto loot.

local THEIRS = 56807                    -- the numbers of the game's own items end before this one, everything above is Ebonhold's
local TORMENT = 1000000                 -- but gear of a Torment is a copy of the game's own, with its number and this on top
local RARE = 3                          -- a blue one, purple and better have higher numbers
local DEAR, TIMES = 1000000, 3          -- what the auction house pays more for, when the panel can't say it: so much copper at least, and so many times what the vendor gives
-- the kinds of trade goods that are materials. The others are bombs, parts and the like.
local MATERIAL = { Cloth = true, Leather = true, ["Metal & Stone"] = true, Meat = true, Herb = true, Elemental = true, Enchanting = true, Jewelcrafting = true, Materials = true, Other = true }
-- the kinds that auto loot has to pick up for them, by the game's numbers
local HOLDS = { saveown = { 7, 9, 15 }, saveboard = { 7 } }

local goods                             -- what trade goods are called in this language

local function IsMaterial(id)
  local name, _, _, _, _, kind, sort = GetItemInfo(id)

  if name and BN.db.asked[name] then
    return true
  end

  local panel = _G.MoophistosTradesmanPanel

  -- the panel has a list of what the daily profession contracts are known to ask for
  if type(panel) == "table" and type(panel.Daily) == "function" and panel.Daily(id) then
    return true
  end

  goods = goods or type(GetAuctionItemClasses) == "function" and select(6, GetAuctionItemClasses()) or "Trade Goods"

  -- in another language the sorts have other names, then all trade goods count
  return kind ~= nil and kind == goods and (MATERIAL[sort] or goods ~= "Trade Goods") and true or false
end

-- Does something need this material: a contract from the call board, something that's made for one, a recipe that isn't gray? The panel knows. Whoever wants to keep only those lets the others go, and as long as
-- nobody can say it, they stay.
local function Needed(id)
  local panel = _G.MoophistosTradesmanPanel

  return BN.opt.savemats ~= "needed" or type(panel) ~= "table" or type(panel.Needed) ~= "function" or BN.Call(panel.Needed, id) ~= false
end

-- Gear, blue or better, that somebody else can still wear: it binds when it's equipped, and nobody has done that yet. Only its tooltip says so.
local boes, boesAt = {}, 0              -- "bag:slot:link" -> true or false, and since when that's known
local AGE = 10                          -- seconds, and it's looked up again

local function IsBoE(bag, slot, link)
  local key, quality = format("%d:%d:%s", bag, slot, link), select(3, GetItemInfo(link))

  if GetTime() - boesAt > AGE then
    boes, boesAt = {}, GetTime()
  end

  if not quality then
    -- the game doesn't know the thing yet
    return false
  elseif boes[key] == nil then
    local free = false

    for _, line in ipairs(quality >= RARE and IsEquippableItem(link) and (BN.TipLines(function(tip) tip:SetBagItem(bag, slot) end)) or {}) do
      if line == ITEM_SOULBOUND then
        free = false
        break
      end

      free = free or line == ITEM_BIND_ON_EQUIP
    end

    boes[key] = free
  end

  return boes[key]
end

Belt.IsBoE = IsBoE

-- Does it bring so much more at the auction house that no vendor should get it by itself? The panel knows the prices.
local function Dear(id, link)
  local panel = _G.MoophistosTradesmanPanel

  if (select(3, GetItemInfo(link)) or 0) < 1 then
    return false
  elseif type(panel) == "table" and type(panel.Dear) == "function" then
    return BN.Call(panel.Dear, link, GetItemCount(id)) == true
  end

  local worth = BN.Worth(link)

  return worth ~= nil and worth >= DEAR and worth > TIMES * (select(11, GetItemInfo(link)) or 0)
end

-- Tomes and recipes for the vendor, a player's wish, off until somebody ticks it. Ebonhold's rules can't do it: nearly all tomes are epic, and by quality and kind nothing epic is sold. What one can still learn stays.
local LEGENDARY = 5
local TOME = 100000                     -- a tome's item is the number of its Echo and this
local recipes                           -- what recipes are called in this language. Tomes are of that kind, too.
local learns, learnsAt = {}, 0          -- item -> can you still learn it, and since when that's known

local function IsRecipe(id)
  recipes = recipes or type(GetAuctionItemClasses) == "function" and select(9, GetAuctionItemClasses()) or "Recipe"

  return select(6, GetItemInfo(id)) == recipes
end

-- does a build that another character of yours follows have this Echo?
local function Elsewhere(group)
  for key, one in pairs(BN.db.characters) do
    local build = type(one) == "table" and one.build and key ~= BN.name .. "-" .. GetRealmName() and BN.BuildById(one.build)

    for _, wish in ipairs(build and build.echoes or {}) do
      if wish.g == group then
        return true
      end
    end
  end

  return false
end

-- what nobody can say yet counts as yes
local function CanLearn(id)
  local echo = BN.Part("PerkDatabase", id - TOME)

  if type(echo) == "table" and echo.isTome then
    local found = BN.Call(BN.Part("PerkService", "GetDiscoveredEchoes"))
    local class = Belt.CLASSES[BN.class]
    local mask = tonumber(echo.classMask) or 0
    local mine = mask == 0 or not class or floor(mask / 2 ^ (class - 1)) % 2 == 1

    return mine and (type(found) ~= "table" or not found[id - TOME]) or Elsewhere(echo.groupId)
  end

  local lines, red = BN.TipLines(function(tip) tip:SetHyperlink("item:" .. id) end)

  for _, line in ipairs(lines) do
    if line == ITEM_SPELL_KNOWN then
      return false
    end
  end

  if not red or not lines[1] or lines[1] == RETRIEVING_ITEM_INFO then
    return true
  end

  -- red, but it's for a profession of yours: you're only not good enough yet
  for index = 1, GetNumSkillLines() or 0 do
    local name, header = GetSkillLineInfo(index)

    for _, line in ipairs(name and not header and lines or {}) do
      if string.find(line, name .. " (", 1, true) then
        return true
      end
    end
  end

  return false
end

local function Learns(id)
  if GetTime() - learnsAt > AGE then
    learns, learnsAt = {}, GetTime()
  end

  if learns[id] == nil then
    learns[id] = CanLearn(id)
  end

  return learns[id]
end

-- why an item is saved: "own", "board" or "learn", or nil
function Belt.Saves(id)
  local recipe = id and BN.opt.selltomes and IsRecipe(id)

  if not id then
    return nil
  elseif recipe and Learns(id) then
    return "learn"
  elseif BN.opt.saveown and not recipe and id >= THEIRS and id % TORMENT >= THEIRS and not IsEquippableItem(id) then
    return "own"
  elseif BN.opt.saveboard and IsMaterial(id) and Needed(id) then
    return "board"
  elseif not GetItemInfo(id) then
    -- the very first one of its kind: the game doesn't know it yet, but the server would sell it already
    return "new"
  end
end

-- The gear in your bags that's too good for a vendor: the number of an item -> "better" than yours, "affix" that you don't know yet, or "auction"
local good, goodAt

-- always: also when the vendor may have it, for the disenchant key
function Belt.Good(always)
  if not BN.opt.savegood and not always then
    return {}
  elseif good and GetTime() - goodAt < 3 then
    return good
  end

  good, goodAt = BN.Gear.Upgrades(), GetTime()

  for id in pairs(good) do
    good[id] = "better"
  end

  local build = BN.Build()

  for _, one in ipairs(Belt.Salvage()) do
    local wanted = false

    for _, family in ipairs(build and build.affixes or {}) do
      wanted = wanted or family == one.family
    end

    -- a lower rank only stays when your build wants that affix
    if one.suits and (one.best or wanted and one.fresh) then
      good[one.id] = good[one.id] or "affix"
    end
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = tonumber(match(link or "", "item:(%d+)"))

      if id and not good[id] and Dear(id, link) then
        good[id] = "auction"
      end
    end
  end

  return good
end

function Belt.IsSaved(id)
  return BN.db.saved[id] ~= nil
end

-- the reason as a word for this addon: "better", "affix", "auction", "own", "board", "learn", "boe", "dust", "yours" or nil
function Belt.ReasonOf(id)
  return BN.db.saved[id]
end

local WHY = { yours = "by mail or bought", own = "Ebonhold's own", boe = "BoE", dust = "to disenchant", board = "for contracts", better = "better than yours", affix = "new affix", auction = "sells at auction", new = "one moment", learn = "can still be learned" }

-- why it's on the list "Never", in words, when it has come there by itself
function Belt.WhySaved(id)
  return BN.db.saved[id] and (WHY[BN.db.saved[id]] or "saved") or nil
end

-- Everything in your bags that would be sold although it should be saved goes on Ebonhold's list "Never". What isn't there any more leaves it again,
-- so that it doesn't get longer and longer. What you've taken off by hand stays off. fresh: right before a sale nothing may be missed.
local told = {}                         -- item -> true: you've read that it stays on there

function Belt.KeepSaved(fresh)
  local never, always = List("never"), List("always")

  if not never or not BN.ready or not BN.Switch.On("belt") then
    return
  elseif fresh then
    good, boes, learns = nil, {}, {}
    BN.Gear.Forget()
  end

  local seen, base, changed, best = {}, {}, false, Belt.Good()
  local saved, unsaved = BN.db.saved, BN.db.unsaved

  -- What you've taken off the list yourself is off, and MooYours has forgotten it with that. When it knows it all the same, another one has come by mail or from a vendor since then.
  for id in pairs(BN.opt.saveyours and unsaved or {}) do
    if MooYours.Of(id) and not saved[id] then
      unsaved[id] = nil
    end
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = tonumber(match(link or "", "item:(%d+)"))

      if id and not base[id] then
        base[id] = best[id] or Belt.Saves(id) or BN.opt.saveyours and MooYours.Of(id) and "yours" or "no"

        -- What you've taken off the list yourself may go. But not to a vendor when it brings a lot more at the auction house, unless that was just what it was on there for.
        if unsaved[id] and unsaved[id] ~= "auction" and BN.opt.savegood and Dear(id, link) then
          base[id] = "auction"
        end

        seen[id] = base[id]
      end

      -- of two that are the same one can be yours for good already, and the other one not
      if id and base[id] == "no" and seen[id] ~= "boe" then
        seen[id] = BN.opt.saveboe and not BN.AutoOf(id) and BN.InLevels(link, BN.opt.boelow, BN.opt.boehigh) and IsBoE(bag, slot, link) and "boe" or BN.Dust.Wants(id, link) and "dust" or seen[id]
      end
    end
  end

  for id, why in pairs(seen) do
    if saved[id] and not never[id] then
      -- your Alt-click on it in a bag has taken it off
      saved[id], unsaved[id], changed = nil, saved[id], true
      MooYours.LetGo(id)
    elseif why ~= "no" and not never[id] and not (always and always[id]) and (not unsaved[id] or why == "auction" and unsaved[id] ~= "auction") then
      if unsaved[id] and not told[id] then
        told[id] = true
        BN.Say("%s stays on the list \"Never\", because it brings a lot more at the auction house than a vendor pays. Take it off once more if a vendor should get it all the same.", (select(2, GetItemInfo(id))) or "It")
      end

      never[id], saved[id], changed = true, why, true
    elseif why ~= "no" and saved[id] and saved[id] ~= why then
      saved[id], changed = why, true
    end
  end

  for id in pairs(saved) do
    if (seen[id] or "no") == "no" then
      never[id], saved[id], changed = nil, nil, true
    end
  end

  if changed then
    BN.Changed()
  end
end

-- does auto loot leave something on the corpses that should be saved?
function Belt.LacksSaved()
  if not Belt.Owns("loot") then
    return false
  end

  for name, kinds in pairs(HOLDS) do
    for _, kind in ipairs(BN.opt[name] and kinds or {}) do
      if not Belt.Takes(kind) then
        return true
      end
    end
  end

  return false
end

-- switches those kinds on, all of them with one message
function Belt.TakeSaved()
  local loot = Belt.Owns("loot") and Belt.Loot()
  local mask = loot and tonumber(loot.classMask) or 0
  local before = mask

  for name, kinds in pairs(HOLDS) do
    for _, kind in ipairs(BN.opt[name] and kinds or {}) do
      if floor(mask / 2 ^ kind) % 2 == 0 then
        mask = mask + 2 ^ kind
      end
    end
  end

  if loot and mask ~= before then
    Belt.SendLoot({ classMask = mask })
    loot.classMask = mask
    BN.Changed()
  end
end

function Belt.SetSave(name, on)
  BN.opt[name] = on and true or false

  if on then
    Belt.TakeSaved()
  end

  Belt.KeepSaved()
  BN.Changed()
end

-- what the board's profession contracts have ever asked for
local function Learn()
  local board = BN.Board()

  for _, one in ipairs(board and board.quests or {}) do
    local _, name = BN.Asks(one)

    if name then
      BN.db.asked[name] = true
    end
  end
end

local wrapped = false

-- Runs something of Ebonhold's while the tomes and recipes that may go stand on its list "Always", and takes them off again right after it. So nothing stays on there, whatever happens to the tick or to this addon.
local function WithTomes(run, ...)
  local never, always = List("never"), List("always")

  if not BN.opt.selltomes or not never or not always or not BN.ready or not BN.Switch.On("belt") then
    return run(...)
  end

  local added = {}

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local id = tonumber(match(GetContainerItemLink(bag, slot) or "", "item:(%d+)"))
      local quality, _, _, _, _, _, _, _, price = select(3, GetItemInfo(id or 0))

      -- like Ebonhold's own rules: nothing legendary, and nothing that no vendor pays for
      if id and not never[id] and not always[id] and (price or 0) > 0 and quality < LEGENDARY and IsRecipe(id) and (BN.db.unsaved[id] or not Belt.Saves(id)) then
        always[id], added[id] = true, true
      end
    end
  end

  local ok, result = pcall(run, ...)

  for id in pairs(added) do
    always[id] = nil
  end

  if not ok then
    error(result, 0)
  end

  return result
end

-- While you loot, each bag says so on its own, many times a second. All of that is one look, a moment later. Right before a sale it looks once more in any case, see below.
local looks = false

BN.On("BAG_UPDATE", function()
  if BN.ready and not looks then
    looks = true
    BN.After(0, function()
      looks = false
      Belt.KeepSaved()
    end)
  end
end)
BN.Start(function()
  MooYours.Keep(BN.Under(BN.me, "yours"))
  MooYours.Listen(function() BN.Safe(Belt.KeepSaved) end)
  BN.Under(BN.db, "asked")
  BN.Under(BN.db, "saved")
  BN.Under(BN.db, "unsaved")
  BN.Every(5, function()
    Learn()

    -- Ebonhold's rules are put together right before it sells. That's the last moment to look at your bags, because the loot of a fight and the sale
    -- after it come at the same time.
    if not wrapped and type(_G.ScrapService) == "table" and type(_G.ScrapService.BuildSellRulesBody) == "function" then
      local before = _G.ScrapService.BuildSellRulesBody

      wrapped = true
      _G.ScrapService.BuildSellRulesBody = function(...)
        BN.Safe(Belt.KeepSaved, true)

        return WithTomes(before, ...)
      end

      -- its list of what goes, and the sale at a merchant of flesh and blood, which doesn't ask the one above
      local scrap = _G.ScrapService
      local sellable, junk = scrap.GetSellableItems, scrap.SellJunk

      scrap.GetSellableItems = sellable and function(...) return WithTomes(sellable, ...) end
      scrap.SellJunk = junk and function(...)
        if BN.opt.selltomes then
          BN.Safe(Belt.KeepSaved, true)
        end

        return WithTomes(junk, ...)
      end
    end

    Belt.KeepSaved()
  end)
end)

-- What would be sold right now: { { id, link, name, icon, quality, count, value }, ... } the dearest first, how many places in the bags, and the copper
function Belt.Selling()
  local scrap = _G.ScrapService
  local items = type(scrap) == "table" and BN.Call(scrap.GetSellableItems) or {}
  local list, byLink, places, sum = {}, {}, 0, 0

  for _, item in ipairs(items) do
    local one = byLink[item.link]
    local _, count = GetContainerItemInfo(item.bag, item.slot)

    if not one then
      local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(item.link)

      one = { id = tonumber(match(item.link, "item:(%d+)")), link = item.link, name = name or "?", quality = quality or 1, icon = icon, count = 0, value = 0 }
      byLink[item.link] = one
      list[#list + 1] = one
    end

    one.count, one.value = one.count + (count or 1), one.value + (item.value or 0)
    places, sum = places + 1, sum + (item.value or 0)
  end

  table.sort(list, function(a, b)
    if a.value ~= b.value then
      return a.value > b.value
    end

    return a.link < b.link
  end)

  return list, places, sum
end

-- a merchant of flesh and blood is open: Ebonhold sells by the same rules there
local function AtMerchant()
  return MerchantFrame ~= nil and MerchantFrame:IsShown() and true or false
end

function Belt.CanSell()
  return Belt.Owns("vendor") or AtMerchant()
end

-- How many things of the list the server would really take, and for how much. What it has refused once is never asked for again.
function Belt.Taken()
  local service = Service()

  if AtMerchant() or not service or type(service.GetSellPreview) ~= "function" then
    local _, places, sum = Belt.Selling()

    return places, sum
  end

  local count, sum = BN.Call(service.GetSellPreview)

  return tonumber(count) or 0, tonumber(sum) or 0
end

function Belt.Sell()
  local service = Service()

  if Belt.Owns("vendor") then
    BN.Call(service.Sell)
  elseif AtMerchant() then
    BN.Call(type(_G.ScrapService) == "table" and _G.ScrapService.SellJunk)
  end

  BN.After(1, BN.Changed)
end

-- Selling by itself. Not after every single thing: in a fight and after one it waits until as many have come together as you want (BN.opt.sellmany), and it goes whenever your bags are nearly full, also without a
-- fight. With "bags nearly full" on the page that's the only reason. The bar says it BN.opt.sellwait seconds before, and with 0 it goes at once.
local TIGHT, REST = 6, 600              -- so few free places, and so many seconds of quiet after a No
local SETTLED, AGAIN = 1, 3             -- seconds until all of the loot is in your bags, and from one sale to the next at least
local LOOT = 10                         -- what comes into your bags so many seconds after a fight is still from it
local REFUSALS = 2                      -- so often in a row the server may not take anything during a fight. Then it waits for the end of each one.
local quiet, soldAt, foughtAt = -9999, -9999, -9999
local fights = { no = 0 }               -- does it buy during a fight? no = how often it hasn't, yes = it has, off = it doesn't
-- while one of these is open nothing goes by itself: what has just come out of the mail or a bank isn't loot
local PLACES = { { "MAIL_SHOW", "MAIL_CLOSED" }, { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, { "GUILDBANKFRAME_OPENED",
  "GUILDBANKFRAME_CLOSED" }, { "TRADE_SHOW", "TRADE_CLOSED" }, { "MERCHANT_SHOW", "MERCHANT_CLOSED" } }
local open = {}

-- The auction house in the background, behind the folded panel, isn't in the way, as long as nothing goes up for sale there.
local function Blocked()
  local panel = _G.MoophistosTradesmanPanel

  for what in pairs(open) do
    if what ~= "AUCTION_HOUSE_SHOW" or type(panel) ~= "table" or type(panel.HouseAway) ~= "function" or not BN.Call(panel.HouseAway) then
      return true
    end
  end

  return false
end

local function Free()
  local count = 0

  for bag = 0, 4 do
    count = count + (GetContainerNumFreeSlots(bag) or 0)
  end

  return count
end

-- Does the server buy during a fight? Until it has once, nobody knows. Ebonhold's own way remembers everything that wasn't taken, and never asks for it again, so the first tries go out by themselves, with the
-- same rules.
local function SellInFight()
  local scrap, send, number = _G.ScrapService, BN.Part("sendToServer"), BN.Part("CS", "REQUEST_TOOLBELT_SELL")
  local rules = type(scrap) == "table" and BN.Call(scrap.BuildSellRulesBody)

  if type(rules) ~= "string" or type(send) ~= "function" or not number then
    fights.off = true
    return
  end

  local items, turns = BN.Call(scrap.GetSellableItems) or {}, 0

  BN.Call(send, number, rules)

  -- one of them has left its place: the server buys. Something new can lie there a moment later, so it looks more than once.
  local function Look()
    turns = turns + 1

    for _, item in ipairs(items) do
      fights.yes = fights.yes or GetContainerItemLink(item.bag, item.slot) ~= item.link
    end

    if fights.yes then
      BN.Changed()
    elseif turns < 6 then
      BN.After(0.5, Look)
    else
      fights.no = fights.no + 1
      fights.off = fights.no >= REFUSALS
      BN.Changed()
    end
  end

  BN.After(0.5, Look)
end

function Belt.SellsItself()
  return BN.Does("autosell") or Belt.Rule("vendorAutoSell")
end

-- Ebonhold's own switch does the same without a word, so only one of them is on
function Belt.SetSelling(on)
  BN.opt.autosell = on and true or false

  if Belt.Rule("vendorAutoSell") then
    Belt.SetRule("vendorAutoSell", false)
  end

  quiet = -9999
  BN.Changed()
end

-- when it has sold something by itself the last time
function Belt.SoldAt()
  return soldAt
end

local function MaySell()
  if fights.off and UnitAffectingCombat("player") then
    return false, "After the fight"
  elseif Blocked() then
    return false, "When you've closed this window"
  end

  return true
end

local function SellAway()
  soldAt = GetTime()

  if UnitAffectingCombat("player") and not fights.yes then
    SellInFight()
  else
    Belt.Sell()
  end
end

-- Is something in your bags that's on the list "Always"? That goes right away and doesn't wait until enough has come together.
local function Marked()
  local always = List("always")

  if always and next(always) then
    for bag = 0, 4 do
      for slot = 1, GetContainerNumSlots(bag) or 0 do
        if always[tonumber(match(GetContainerItemLink(bag, slot) or "", "item:(%d+)"))] then
          return true
        end
      end
    end
  end

  return false
end

local due = false                       -- it looks at your bags in a moment
local AutoSell

local function LookSoon(seconds)
  if BN.Does("autosell") and not due then
    due = true
    BN.After(seconds, function()
      due = false
      AutoSell()
    end)
  end
end

function AutoSell()
  if not BN.Does("autosell") or not Belt.Owns("vendor") or BN.HasSoon("sell") or GetTime() < quiet or UnitIsDeadOrGhost("player") or not MaySell() then
    return
  elseif GetTime() - soldAt < AGAIN then
    LookSoon(soldAt + AGAIN - GetTime() + 0.1)
    return
  end

  local tight = Free() <= TIGHT

  -- without a fight only full bags are a reason
  if not tight and (BN.opt.sellfull or not UnitAffectingCombat("player") and GetTime() - foughtAt > LOOT) then
    return
  end

  Belt.KeepSaved(true)

  local count, sum = Belt.Taken()

  if count < BN.opt.sellmany and not (count > 0 and (tight or Marked())) then
    return
  elseif BN.opt.sellwait <= 0 and not BN.opt.ask and not UnitIsAFK("player") then
    SellAway()
    return
  end

  BN.Soon({ key = "sell", text = "Selling " .. BN.Plural(count, "thing"), why = "for " .. BN.Money(sum), seconds = BN.opt.sellwait, run = SellAway, stop = function()
    quiet = GetTime() + REST
    BN.Say("Nothing gets sold for ten minutes. The list is on the page Toolbelt: a click there puts something on \"Never\".")
  end, can = MaySell })
end

local function Soonest()
  LookSoon(SETTLED)
end

BN.On("PLAYER_REGEN_ENABLED", function()
  foughtAt = GetTime()
  Soonest()
end)
BN.On("BAG_UPDATE", Soonest)
-- a trip closes all of them
BN.On("PLAYER_ENTERING_WORLD", function()
  for name in pairs(open) do
    open[name] = nil
  end
end)

for _, pair in ipairs(PLACES) do
  BN.On(pair[1], function() open[pair[1]] = true end)
  BN.On(pair[2], function()
    open[pair[1]] = nil
    Soonest()
  end)
end

-- a merchant who repairs is open
local function Smith()
  local cost, can

  if AtMerchant() and CanMerchantRepair and CanMerchantRepair() then
    cost, can = GetRepairAllCost()
  end

  return can and cost and cost > 0 and cost or nil
end

-- how good your gear still is, in percent, and what a repair costs in copper
function Belt.Gear()
  local service, state = Service(), State()

  return service and BN.Call(service.GetDurabilityPct) or nil, Smith() or state and tonumber(state.repairCost) or 0
end

function Belt.CanRepair()
  local good, cost = Belt.Gear()

  return Smith() ~= nil or Belt.Owns("vendor") and (cost > 0 or good and good < 100) or false
end

function Belt.Repair()
  local service = Service()

  if Smith() then
    RepairAllItems()
    BN.After(1, BN.Changed)
  elseif service and Belt.Owns("vendor") then
    BN.Call(service.Repair)
    BN.After(1, BN.Changed)
  end
end

-- Auto loot. For each quality one of four things happens: the server's numbers for them are 0 leave it, 1 take it, 2 disenchant it, 3 destroy it.
-- They're all in one number, four bits for each quality. The kinds of things are bits, too.

Belt.LEAVE, Belt.TAKE, Belt.DUST, Belt.DESTROY = 0, 1, 2, 3
Belt.LOOTED = { { 0, "Gray" }, { 1, "White" }, { 2, "Green" }, { 3, "Blue" }, { 4, "Epic" }, { 5, "Legendary" } }
-- { the game's number of the class, words }
Belt.KINDS = { { 2, "Weapons" }, { 4, "Armor" }, { 0, "Consumables" }, { 7, "Trade goods" }, { 3, "Gems" }, { 9, "Recipes" }, { 16, "Glyphs" }, { 1, "Bags" }, { 6, "Ammo" },
  { 11, "Quivers" }, { 5, "Reagents" }, { 15, "Other things" } }
-- { words, tip, what happens to gray, white, green, blue, epic and legendary things }
Belt.LOOTS = {
  { "Take everything", "Everything goes into your bags.", { 1, 1, 1, 1, 1, 1 } },
  { "Leave the gray", "Gray things stay on the corpse, all others go into your bags.", { 0, 1, 1, 1, 1, 1 } },
  { "Destroy the gray", "Gray things are destroyed, so that the corpses go away. All others go into your bags.", { 3, 1, 1, 1, 1, 1 } },
}

local function Loot()
  local state = State()

  return state and type(state.loot) == "table" and state.loot or nil
end

Belt.Loot = Loot

function Belt.Looting()
  local loot = Loot()

  return loot and loot.on and true or false
end

local function Send(fields)
  local service = Service()

  if service and Belt.Owns("loot") then
    BN.Call(service.SetLoot, fields)
    BN.After(0.5, BN.Changed)
  end
end

Belt.SendLoot = Send

function Belt.SetLooting(on)
  Send({ on = on and true or false })
end

function Belt.Action(quality)
  local loot = Loot()

  return loot and floor((tonumber(loot.qualityActions) or 0) / 16 ^ quality) % 16 or 0
end

local function Pack(actions)
  local sum = 0

  for quality = 0, 7 do
    sum = sum + actions[quality] * 16 ^ quality
  end

  return sum
end

local function Actions()
  local actions = {}

  for quality = 0, 7 do
    actions[quality] = Belt.Action(quality)
  end

  return actions
end

function Belt.SetAction(quality, action)
  local actions, loot = Actions(), Loot()

  actions[quality] = action

  if loot then
    Send({ qualityActions = Pack(actions) })
    -- at once: the server's answer comes a moment later
    loot.qualityActions = Pack(actions)
    BN.Changed()
  end
end

function Belt.UseLoot(preset)
  local actions, loot = Actions(), Loot()

  for index, action in ipairs(preset[3]) do
    actions[index - 1] = action
  end

  if loot then
    Send({ qualityActions = Pack(actions) })
    loot.qualityActions = Pack(actions)
    BN.Changed()
  end
end

function Belt.IsLoot(preset)
  for index, action in ipairs(preset[3]) do
    if Belt.Action(index - 1) ~= action then
      return false
    end
  end

  return true
end

function Belt.Takes(kind)
  local loot = Loot()

  return loot and floor((tonumber(loot.classMask) or 0) / 2 ^ kind) % 2 == 1 or false
end

function Belt.SetTakes(kind, on)
  local loot = Loot()

  if loot and Belt.Takes(kind) ~= (on and true or false) then
    local mask = (tonumber(loot.classMask) or 0) + (on and 1 or -1) * 2 ^ kind

    Send({ classMask = mask })
    loot.classMask = mask
    BN.Changed()
  end
end

-- Salvage: the anvil takes the affix out of a piece of gear. The gear is gone after that, and you know the affix for good.

Belt.CLASSES = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }

local function Affixes()
  local service = _G.ExtractionService

  return type(service) == "table" and type(service.affixByEnchant) == "table" and service or nil
end

-- what an affix does. Ebonhold marks the number in it, and writes from where to where it goes.
local function Words(text)
  text = gsub(gsub(tostring(text or ""), "@value@(.-)@value@", "%1"), " ?@range@.-@range@", "")

  return (gsub(text, "|", ""))
end

-- the highest rank of an affix that you know, 0 for none
local function Known(service, family)
  local best = 0

  for _, affix in ipairs(type(service.learnedAffixes) == "table" and service.learnedAffixes or {}) do
    if affix.learned and affix.familyId == family and (affix.rank or 0) > best then
      best = affix.rank
    end
  end

  return best
end

local function Suits(mask)
  local class = Belt.CLASSES[BN.class]

  return (mask or 0) == 0 or class ~= nil and floor(mask / 2 ^ (class - 1)) % 2 == 1
end

-- The gear in your bags with an affix: { bag, slot, link, name, icon, quality, affix = its name, rank, cost, fresh = you'd learn something, suits = your
-- class can use it, known = the rank that you know, worth = what it brings at the auction house, when Moophisto's Tradesman Panel knows it, best = this is the piece to
-- learn it from }. What you'd learn comes first. Only rank V is worth destroying something for, so nothing below that is ever offered. It has to be picked by hand.
function Belt.Salvage()
  local service, list = Affixes(), {}

  for bag = 0, service and 4 or -1 do
    for slot = 1, GetContainerNumSlots(bag) do
      local link = GetContainerItemLink(bag, slot)
      local ending = tonumber(link and match(link, "item:%d+:%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)") or 0) or 0
      local affix = ending > 0 and service.affixByEnchant[ending]

      if affix then
        local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(link)
        local known = Known(service, affix.familyId)

        list[#list + 1] = { id = tonumber(match(link, "item:(%d+)")), bag = bag, slot = slot, link = link, name = name or "?", quality = quality or 1, icon = icon, affix = affix.name or "?", rank = affix.rank or 0, cost = tonumber(
          affix.extractCost) or 0, known = known, fresh = known < (affix.rank or 0), suits = Suits(affix.classMask), words = Words(affix.text), family = affix.familyId, sort = (BN.Affix(affix.familyId) or {}).sort, worth =
            BN.Worth(link) }
      end
    end
  end

  -- one piece for each affix is enough
  local best = {}

  for _, one in ipairs(list) do
    one.low = one.rank < #BN.ROMAN

    if one.fresh and not one.low and not best[one.family] then
      best[one.family] = one
    end
  end

  for _, one in ipairs(list) do
    one.best = best[one.family] == one
  end

  table.sort(list, function(a, b)
    local one, two = (a.best and a.suits and 4 or 0) + (a.best and 2 or 0) + (a.fresh and 1 or 0), (b.best and b.suits and 4 or 0) + (b.best and 2 or 0) + (b.fresh and 1 or 0)

    if one ~= two then
      return one > two
    elseif a.rank ~= b.rank then
      return a.rank > b.rank
    elseif a.affix ~= b.affix then
      return a.affix < b.affix
    end

    return a.bag * 100 + a.slot < b.bag * 100 + b.slot
  end)

  return list
end

-- without the anvil from the shop it only works next to a real one, while its window is open
function Belt.CanSalvage()
  local frame = _G.EbonholdExtractionFrame

  return Affixes() ~= nil and (Belt.Owns("anvil") or type(frame) == "table" and frame.IsShown and frame:IsShown() and true) or false
end

local job                               -- what is being learned right now: { list, at, index, done, why, paying = the gold for it is on its way }

function Belt.Learning()
  return job
end

local function Finish(why)
  local one = job

  job = nil

  if one then
    BN.Say(one.done > 0 and "Learned %s.%s" or "Nothing learned.%s", unpack(one.done > 0 and { BN.Plural(one.done, "affix", "affixes"), why and " " .. why or "" } or { why and " " .. why or "" }))
    BN.Changed()
  end
end

local function Next()
  if not job then
    return
  end

  job.index = job.index + 1

  local one = job.list[job.index]

  if not one then
    Finish()
  elseif UnitIsDeadOrGhost("player") or UnitAffectingCombat("player") then
    Finish("Not during a fight.")
  elseif GetContainerItemLink(one.bag, one.slot) ~= one.link then
    -- it isn't there any more: never destroy what has come into its place
    Next()
  elseif GetMoney() < one.cost then
    Finish("You don't have enough gold for the next one.")
  else
    job.at, job.why = GetTime(), nil
    -- the server counts the places in a bag from 0, and the backpack is a part of your body
    BN.Call(Affixes().RequestExtraction, one.bag == 0 and 255 or 18 + one.bag, one.bag == 0 and 22 + one.slot or one.slot - 1)
  end
end

-- What learning from these pieces costs, for how many of them the gold on hand is enough, and the smallest sum that's enough for one more
function Belt.Price(list)
  local sum, enough, need = 0, 0, nil

  for _, one in ipairs(list) do
    sum = sum + one.cost

    if sum <= GetMoney() then
      enough = enough + 1
    else
      need = need or sum
    end
  end

  return sum, enough, need
end

-- Learns the affixes of these pieces, one after the other. All of them are gone after that, so it's only done after a question with their names in it.
-- When the gold on hand isn't enough for all of them, the rest comes out of the Warband bank before anything is destroyed.
function Belt.Learn(list)
  if job or not list[1] or not Belt.CanSalvage() then
    return
  end

  local mine = { list = list, index = 0, done = 0, at = GetTime() }
  local sum, _, need = Belt.Price(list)

  job = mine

  if not need or not BN.CanPay(need) then
    return Next()
  end

  mine.paying = true
  BN.Changed()
  BN.Pay(need, sum, function(ok)
    if job ~= mine then
      return
    end

    mine.paying = nil

    if ok and not Belt.CanSalvage() then
      Finish("The gold is here. Open the anvil again and go on.")
    else
      Next()                            -- without it: as many as the gold on hand is enough for
    end
  end)
end

local function Watch()
  if job and job.paying and GetTime() - job.at > BANK then
    return Finish("Your bank hasn't answered.")
  end

  local one = job and job.list[job.index]

  if not one or job.rest and GetTime() < job.rest then
    return
  elseif job.rest then
    job.rest = nil
    Next()
  elseif GetContainerItemLink(one.bag, one.slot) ~= one.link then
    job.done, job.rest = job.done + 1, GetTime() + BREATH
    BN.Changed()
  elseif job.why then
    Finish(job.why)
  elseif GetTime() - job.at > PATIENCE then
    Finish("The server hasn't answered.")
  end
end

-- Gold for something that costs this much copper. What's missing comes out of the Warband bank, when Moophisto's Tradesman Panel is there and its owner wants
-- that: at a bank, or anywhere with the portable one from Ebonhold's shop.

local function Purse(name)
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel[name]) == "function" and panel[name] or nil
end

-- can it be paid, with the bank's help if need be?
function BN.CanPay(copper)
  return GetMoney() >= copper or Purse("CanPay") ~= nil and BN.Call(Purse("CanPay"), copper) == true
end

-- need: what has to be on hand. most: take out enough for this much, so that several things only need one trip. done(ok) comes when it's there, or not.
function BN.Pay(need, most, done)
  local Draw = Purse("Draw")

  if GetMoney() >= need or not Draw then
    return done(GetMoney() >= need)
  end

  BN.Call(Draw, need, most, function(ok)
    BN.After(0.1, function() done(ok and GetMoney() >= need) end)
  end)
end

-- What something brings at the auction house in copper, when Moophisto's Tradesman Panel is there and has seen it. nil: nobody knows.
function BN.Worth(link)
  local panel = _G.MoophistosTradesmanPanel

  return type(panel) == "table" and type(panel.Worth) == "function" and BN.Call(panel.Worth, link) or nil
end

-- Copper in words, with the game's colors: "34g 20s"
function BN.Money(copper)
  copper = floor((copper or 0) + 0.5)

  local gold, silver = floor(copper / 10000), floor(copper / 100) % 100

  if gold >= 100 then
    return BN.Number(gold) .. "|cffffd700g|r"
  elseif gold > 0 then
    return gold .. "|cffffd700g|r" .. (silver > 0 and " " .. silver .. "|cffc7c7cfs|r" or "")
  elseif silver > 0 then
    return silver .. "|cffc7c7cfs|r" .. (copper % 100 > 0 and " " .. copper % 100 .. "|cffeda55fc|r" or "")
  end

  return copper % 100 .. "|cffeda55fc|r"
end

-- Ebonhold's own two windows for this give way to the page here, if you want that
local OWN = { vendor = "ProjectEbonholdPeddlerPanel", loot = "ProjectEbonholdScavengersEyePanel" }
local wanted = {}                       -- somebody wants to see one of them, until it closes

-- shows one of them. Returns false when it isn't there.
function Belt.Theirs(part)
  local frame = _G[OWN[part]]

  if type(frame) ~= "table" or not frame.Show then
    return false
  end

  wanted[part] = true
  BN.Tools.CloseView(part)
  frame:Show()

  return true
end

BN.Start(function()
  local service = Service()

  if service and type(service.OnChange) == "function" then
    BN.Call(service.OnChange, BN.Changed)
  end

  for part, name in pairs(OWN) do
    local frame = _G[name]

    if type(frame) == "table" and frame.HookScript then
      frame:HookScript("OnShow", function(self)
        if BN.Does("belt") and not wanted[part] then
          self:Hide()
          BN.OpenPage("belt", part)
        end
      end)
      frame:HookScript("OnHide", function() wanted[part] = nil end)
    end
  end

  if type(_G.ExtractionUI) == "table" and type(_G.ExtractionUI.OnExtractionFail) == "function" then
    hooksecurefunc(_G.ExtractionUI, "OnExtractionFail", function(reason)
      if job then
        job.why = type(reason) == "string" and reason ~= "" and reason or "It didn't work."
      end
    end)
  end

  BN.Every(0.2, Watch)
end)

-- what's in the bags changes what would be sold
local soon = false

for _, event in ipairs({ "BAG_UPDATE", "UPDATE_INVENTORY_DURABILITY", "MERCHANT_SHOW", "MERCHANT_CLOSED" }) do
  BN.On(event, function()
    if not soon then
      soon = true
      BN.After(0.3, function()
        soon = false

        if BN.PageOpen("belt") or BN.PageOpen("anvil") then
          BN.Changed()
        end
      end)
    end
  end)
end
