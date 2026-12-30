-- The way to a Tormented Artisan: what it takes before a profession can make Ebonhold's Tormented things, for each of the nine that can. The rules and
-- places are from Ebonhold's player guide and its changelogs. Where you stand is read from the game, so the steps tick themselves off.

local _, TP = ...
local CreateFrame = MooSize.Frame

local format = string.format

local NODE, SPELL = 998, 2310010        -- Torment Artisan in the skill tree
local FULL = 450                        -- the skill that the Torment Masters ask for
local COST = 16                         -- Artisan Souls for it, as long as the tree can't be asked
local ANY = "250 to 10,000 gold each. You have to know the normal recipe first."

-- name: the same as in TP.TRADES. who, shop, x, y: the trainer in Dalaran that the Torment Master stands next to. makes: what it's good for. needs, reagent:
-- the materials that only come from Torment, see Reagents.lua. order: what the board has asked for once a week.
TP.ARTISANS = {
  { name = "alchemy", who = "Linzy Blackbolt", shop = "The Agronomical Apothecary", x = 42.6, y = 32.1,
    makes = "Potions and flasks with twice the effect, the Runic Omni-Potion that you can sell, and endless potions that you learn as a spell.",
    needs = "Tormented Herbs. Herbalists pick them while Torment is on, and bosses drop them.", reagent = 195008,
    order = "Potions of Speed or a Flask of the Frost Wyrm" },
  { name = "blacksmithing", who = "Alard Schmied", shop = "Tanks for Everything", x = 45.3, y = 27.7,
    makes = "Armor and weapons of Torment quality, like the Ornate and Savage Saronite sets, and Socket Engraving: a socket for a piece that has none.",
    needs = "Tormented Bars. They're smelted from Tormented Ore, which miners find while Torment is on.", reagent = 195001,
    order = "a Titanium Plating or a Titanium Weapon Chain" },
  { name = "enchanting", who = "Enchanter Nalthanis", shop = "Simply Enchanting", x = 39.0, y = 39.8, master = "Sorrath the Silent",
    makes = "Enchants with twice the effect, for rings, too. On a vellum you can sell them.",
    needs = "Tormented Essence. It's what's left when you disenchant gear of Torment quality.", reagent = 195011,
    order = "a scroll of Berserking or Powerful Stats" },
  { name = "engineering", who = "Timofey Oshenko", shop = "Like Clockwork", x = 38.4, y = 25.9,
    makes = "Nitro Boosts and Hyperspeed Accelerators that last longer and are ready again sooner, scopes, and gear of Torment quality.",
    needs = "Tormented Components. Engineers make them themselves.", reagent = 195002,
    order = "a Heartseeker Scope" },
  { name = "inscription", who = "Professor Pallin", shop = "The Scribes' Sacellum", x = 41.6, y = 37.2,
    makes = "Stronger glyphs, and arcanums and shoulder inscriptions with twice the stats of the ones that vendors have. You can sell them.",
    needs = "Tormented Ink. It's made from Tormented Herbs, which herbalists pick while Torment is on.", reagent = 195010,
    order = "two scrolls of Strength or Agility VIII" },
  { name = "jewelcrafting", who = "Timothy Jones", shop = "Cartier & Co.", x = 40.7, y = 35.4,
    makes = "Gems with twice the stats, and rings and necks of Torment quality.",
    needs = "Tormented Shards. The Tormented Ore for prospecting is mined while Torment is on.", reagent = 195003,
    order = "a Bold or Runed Cardinal Ruby" },
  { name = "leatherworking", who = "Diane Cannings", shop = "Legendary Leathers", x = 34.7, y = 28.6,
    makes = "The Eviscerator, Overcast, Swiftarrow and Stormhide sets, linings for bracers, leg armor, and two reagent bags with 36 slots.",
    needs = "Tormented Leather. It's made from Tormented Hide, which you get by skinning while Torment is on. Bosses drop it, too.", reagent = 195005,
    order = "an Icescale or Frosthide Leg Armor" },
  { name = "tailoring", who = "Charles Worth", shop = "Talismanic Textiles", x = 36.1, y = 33.6,
    makes = "The Black Duskweave set, embroideries with twice the effect, spellthreads, and bags with 26 and 36 slots.",
    needs = "Bolts of Tormented Cloth. The cloth drops from enemies that carry cloth, and from bosses, while Torment is on.", reagent = 195007,
    order = "a Brilliant or Sapphire Spellthread" },
  { name = "cooking", who = "Katherine Lee", shop = "A Hero's Welcome", x = 40.6, y = 64.9, only = "Players say that this one is only here, in the Alliance's inn.",
    makes = "Food with twice the effect, like the Tormented Fish Feast.",
    needs = "Tormented Meat and Tormented Fish from Northrend. Northern Spices are 25 gold for 10 at the cooking supplies in Dalaran.", reagent = 195012,
    order = "a Fish Feast or Firecracker Salmon" },
  -- no Torment Master, but everything starts with them
  { name = "gathering", title = "Gathering", icon = "INV_Pick_02",
    makes = "Mining, Herbalism and Skinning have no Torment Master. But what they find is what all the others need, and what sells." },
}

local byName = {}

for _, one in ipairs(TP.ARTISANS) do
  byName[one.name] = one
end

function TP.ArtisanInfo(name)
  return byName[name]
end

-- The nodes of the skill tree up to Torment Artisan, the first one first. Nothing of the tree has to be open for that.
local way

local function Way()
  local tree = not way and type(_G.TalentDatabase) == "table" and _G.TalentDatabase[0]

  if way or type(tree) ~= "table" or type(tree.nodes) ~= "table" then
    return way
  end

  local byId, goal = {}, nil

  for _, one in ipairs(tree.nodes) do
    byId[one.id] = one
    goal = type(one.spells) == "table" and one.spells[1] == SPELL and one.id or goal
  end

  goal = goal or byId[NODE] and NODE

  if not goal then
    return nil
  end

  -- back from there, step by step, until one is a beginning of the tree
  local from, list, at = { [goal] = false }, { goal }, 1

  while list[at] do
    local id = list[at]

    if byId[id] and byId[id].isStart then
      way = {}

      while id do
        way[#way + 1] = byId[id]
        id = from[id]
      end

      return way
    end

    for _, link in ipairs(type(tree.links) == "table" and tree.links or {}) do
      local other = link[1] == id and link[2] or link[2] == id and link[1]

      if other and byId[other] and from[other] == nil then
        from[other], list[#list + 1] = id, other
      end
    end

    at = at + 1
  end

  way = { byId[goal] }

  return way
end

-- Torment Artisan: { learned = true, false or nil as long as the server hasn't said, souls = how many you have, need = how many are missing for it all
-- in all }
function TP.ArtisanNode()
  local bridge = TP.Part("SkillTree", "RebuildBridge")
  local ranks = type(bridge) == "table" and TP.Call(bridge.ValidatedRanks)
  local path, need = Way(), 0
  local kept = type(TP.realm.artisan) == "table" and TP.realm.artisan or {}

  TP.realm.artisan = kept
  ranks = type(ranks) == "table" and ranks or nil

  for _, one in ipairs(path or {}) do
    local costs = type(one.soulPointsCosts) == "table" and one.soulPointsCosts or {}

    for rank = (ranks and tonumber(ranks[one.id]) or 0) + 1, #costs do
      need = need + (tonumber(costs[rank]) or 0)
    end
  end

  if ranks and path then
    kept.learned = (tonumber(ranks[path[#path].id]) or 0) > 0
    kept.souls = tonumber((TP.Call(bridge.Pool, "artisan"))) or kept.souls
  end

  return { learned = kept.learned, souls = kept.souls, need = path and need or COST }
end

-- how many recipes of each profession you know, the normal and the Tormented ones
local counted, countedFrom = nil, nil

local function Count()
  local recipes = TP.Recipes()

  if countedFrom ~= recipes then
    counted, countedFrom = { normal = {}, tormented = {}, any = false }, recipes

    for _, recipe in ipairs(recipes) do
      local kind = TP.IsTormented(recipe) and "tormented" or "normal"

      counted[kind][recipe.trade] = (counted[kind][recipe.trade] or 0) + 1
      counted.any = counted.any or kind == "tormented"
    end
  end

  return counted
end

-- Where you stand with a profession: { info, title, icon, rank = nil when you don't have it, top, normal, tormented = how many recipes you know of each,
-- learned, souls, need, done }
function TP.Artisan(name)
  local info, trade = byName[name], TP.Trade(name)
  local state = TP.ArtisanNode()

  state.info, state.title, state.icon = info, info.title or trade and trade.title or name, info.icon or trade and trade[3]
  for _, one in ipairs(TP.Trades()) do
    if one.name == name then
      state.rank, state.top = one.rank or 0, one.top
    end
  end

  local count = Count()

  state.normal, state.tormented = count.normal[name] or 0, count.tormented[name] or 0
  -- nobody can learn a Tormented recipe without it
  state.learned = count.any or state.learned
  state.done = state.learned and state.tormented > 0

  return state
end

local function OpenTree()
  if type(SetCollectionsJournalShown) == "function" then
    TP.Call(SetCollectionsJournalShown, true, 2)
  else
    TP.Tell("Open the skill tree with its button next to your talents.", true)
  end
end

-- The steps: { done = true, false, or nil when there's nothing to tick off, title, note, button, run }
function TP.ArtisanSteps(name)
  local state, steps = TP.Artisan(name), {}
  local info, title = state.info, state.title

  local function Step(done, words, note, button, run)
    steps[#steps + 1] = { done = done, title = words, note = note, button = button, run = run }
  end

  if name == "gathering" then
    Step(nil, "Turn Torment on", "You can do that in an inn or a capital city. Then ore, herbs and hides come as Tormented ones, too.")
    Step(nil, "Take the gathering nodes in the skill tree", "Miner's Fortune, Herbalist's Bounty and Butcher's Yield: 10% more each time. A node costs one Artisan Soul.", "Open the tree",
      OpenTree)
    Step(nil, "Wear the gear of your profession", "It takes the skill from 450 up to 525. Each point is about 0.5% more in every node and every hide.")
    Step(nil, "Bring it to your crafter", "Tormented Ore, Herb, Hide and Cloth go into Moo's Piggy Bank, where all of your characters can get them.", "Fill the bank", function()
      TP.Go("storage")
      TP.ShowBulk()
    end)

    return steps, state
  end

  local learned, souls, need = state.learned, state.souls, state.need

  Step(learned or souls and souls >= need or false, learned and "Artisan Souls: you've collected enough" or souls and format("Collect %d Artisan Souls, you have %d", need, souls) or format(
    "Collect %d Artisan Souls", need), "Every profession contract of the call board pays one, at any level. You can buy what it wants.", "My contracts", function() TP.Go("quests") end)
  Step(learned or false, learned and "Torment Artisan is yours" or "Take Torment Artisan in the skill tree", learned and "It goes for all of these professions, and it stays when you prestige."
    or "In its Professions part, left of the experience nodes, after Artisan's Insight. It stays when you prestige." .. (learned == nil and " Open the tree once, then I see if you have it."
    or ""), not learned and "Open the tree" or nil, OpenTree)
  Step(state.rank ~= nil and state.rank >= FULL, state.rank == nil and format("Learn %s and raise it to %d", title, FULL) or state.rank >= FULL and format("%s is at %d", title, state.rank)
    or format("Raise %s to %d, it's at %d", title, FULL, state.rank), state.rank and state.rank >= FULL and "Gear for your profession raises it even more, up to 525."
    or "Contracts pay a Scroll of Practice, too: a right-click gives 10 points in that profession.", state.rank and state.rank < FULL and "What gives skill" or nil, function()
      TP.ShowRecipes(name, "skill")
    end)
  Step(state.tormented > 0, state.tormented > 0 and format("You know %d Tormented %s", state.tormented, state.tormented == 1 and "recipe" or "recipes") or "Buy recipes from the Torment Master",
    format("%s in Dalaran, next to %s in %s. %s", info.master or "Stands", info.who, string.gsub(info.shop, "%.$", ""), info.only or ANY), "Show the way", function()
      TP.ShowDalaran(info.x, info.y, format("%s: Torment Master", title))
    end)
  Step(nil, "Get the materials", info.needs, "Where to get it", function() TP.ShowReagents(info.reagent) end)
  Step(nil, "Once a week: a Torment order", format("The call board wants something Tormented and pays Orbs of Lost Memories and Soul Shards. It has asked for %s before.", info.order))

  return steps, state
end

-- The way in Dalaran: the city's map with a mark on it

local pin

function TP.ShowDalaran(px, py, words)
  local bull = _G.BullNecessities

  -- somebody can lead you there
  if type(bull) == "table" and type(bull.Lead) == "function" then
    local ok, yes = pcall(bull.Lead, "Dalaran", px, py, words)

    if ok and yes then
      return
    end
  end

  if InCombatLockdown() then
    return TP.Tell("Not during a fight.", true)
  end

  if not pin then
    pin = CreateFrame("Frame", nil, WorldMapButton)
    pin:SetWidth(30)
    pin:SetHeight(30)
    pin:SetFrameStrata("FULLSCREEN")
    pin.face = pin:CreateTexture(nil, "OVERLAY")
    pin.face:SetTexture("Interface\\AddOns\\MoophistosTradesmanPanel\\Icon")
    pin.face:SetAllPoints()
    pin.words = MooSize.Text(pin, "GameFontNormalLarge")
    pin.words:SetPoint("TOP", pin, "BOTTOM", 0, -2)
    WorldMapButton:HookScript("OnUpdate", function()
      TP.UI.Show(pin, pin.x and GetMapInfo() == "Dalaran" and (GetCurrentMapDungeonLevel() or 0) <= 1)
    end)
    WorldMapFrame:HookScript("OnHide", function() pin.x = nil end)
  end

  if not WorldMapFrame:IsShown() then
    ToggleFrame(WorldMapFrame)
  end

  for index = 1, select("#", GetMapZones(4)) do
    SetMapZoom(4, index)

    if GetMapInfo() == "Dalaran" then
      break
    end
  end

  if (GetNumDungeonMapLevels() or 0) > 1 then
    SetDungeonMapLevel(1)
  end

  pin.x = px
  pin.words:SetText(words)
  pin:ClearAllPoints()
  pin:SetPoint("CENTER", WorldMapButton, "TOPLEFT", px / 100 * WorldMapButton:GetWidth(), -py / 100 * WorldMapButton:GetHeight())
end
