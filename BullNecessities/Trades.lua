-- The bar with your professions: a tab for each one that this character has, right on the screen, and one for what's done with a click on a thing in your bags: Disenchant, Prospecting and Milling. A left-click
-- opens the recipes on the page Professions, a right-click the game's own window, or what else belongs to it: a campfire for the cook, "Find Minerals" for the miner. Like the other bars it can be dragged
-- anywhere, folds up, and unfolds in the direction that you like (Strip.lua). It's off until you switch it on.

local _, BN = ...

local UI = BN.UI
local format = string.format

local SIZE = 32
local ICONS = "Interface\\Icons\\"
local GOLD = { 0.88, 0.65, 0.15 }

-- { what it's called here, its spell, icon, the color of its tile in the simple look, does = what a click does when it has no recipes: "find", "farm" or "cast", other = a spell for the right-click, mark = the
-- spell in the spellbook that says you have it, line = the spell that's called like the skill, more = a spell that wants a click on a thing, with a tab of its own }
local LIST = {
  { "alchemy", 2259, "Trade_Alchemy", 0.3, 0.6, 0.24 },
  { "blacksmithing", 2018, "Trade_BlackSmithing", 0.37, 0.42, 0.51 },
  { "enchanting", 7411, "Trade_Engraving", 0.48, 0.33, 0.82, more = 13262 },
  { "engineering", 4036, "Trade_Engineering", 0.76, 0.44, 0.18 },
  { "herbalism", 2383, "Spell_Nature_NatureTouchGrow", 0.3, 0.6, 0.24, does = "find", farm = "herb" },
  { "inscription", 45357, "INV_Inscription_Tradeskill01", 0.25, 0.37, 0.77, more = 51005 },
  { "jewelcrafting", 25229, "INV_Misc_Gem_01", 0.84, 0.27, 0.2, more = 31252 },
  { "leatherworking", 2108, "INV_Misc_ArmorKit_17", 0.73, 0.54, 0.29 },
  { "mining", 2656, "Trade_Mining", 0.61, 0.64, 0.17, line = 2575, other = 2580 },
  { "skinning", 8613, "INV_Misc_Pelt_Wolf_01", 0.76, 0.44, 0.18, does = "farm", farm = "leather" },
  { "tailoring", 3908, "Trade_Tailoring", 0.66, 0.29, 0.69 },
  { "cooking", 2550, "INV_Misc_Food_15", 0.84, 0.27, 0.2, other = 818 },
  { "firstaid", 3273, "Spell_Holy_SealOfSacrifice", 0.85, 0.33, 0.5 },
  { "fishing", 7620, "Trade_Fishing", 0.24, 0.56, 0.86, does = "cast" },
  { "runeforging", 53428, "Spell_DeathKnight_FrozenRuneWeapon", 0.24, 0.56, 0.86, does = "cast" },
  { "lockpicking", 1804, "Spell_Nature_MoonKey", 0.37, 0.42, 0.51, does = "cast" },
}
-- the skill that has no spell with its name
local HERBS = { deDE = "Kr\195\164uterkunde", frFR = "Herboristerie", esES = "Herborister\195\173a", esMX = "Herborister\195\173a" }

local Trades = {}

BN.Trades = Trades

local bar
local all = {}                          -- the tabs: the name of a profession, or the number of a spell -> its tab

-- its name in the game's language, when it's in your spellbook
local function Known(spell)
  local name = spell and GetSpellInfo(spell)

  return name and GetSpellInfo(name) and name or nil
end

local function Title(one)
  return one[1] == "herbalism" and (HERBS[GetLocale()] or "Herbalism") or GetSpellInfo(one.line or one[2]) or one[1]
end

-- the same for one by what it's called here, also when you haven't learned it
function Trades.Title(name)
  for _, one in ipairs(LIST) do
    if one[1] == name then
      return Title(one)
    end
  end
end

function Trades.Icon(name)
  for _, one in ipairs(LIST) do
    if one[1] == name then
      return ICONS .. one[3]
    end
  end
end

-- How good you are at each of them: the name of the skill -> { rank, the highest that you can have right now }
local function Ranks()
  local list = {}

  for index = 1, GetNumSkillLines() or 0 do
    local name, header, _, rank, _, _, top = GetSkillLineInfo(index)

    if name and not header then
      list[name] = { rank or 0, top or 0 }
    end
  end

  return list
end

-- The professions of this character: { name, title, rank, top, one = its line of the list above }
function Trades.Mine()
  local list, ranks = {}, Ranks()

  for _, one in ipairs(LIST) do
    if Known(one[2]) then
      local title = Title(one)
      local skill = ranks[title]

      list[#list + 1] = { name = one[1], title = title, rank = skill and skill[1], top = skill and skill[2], one = one }
    end
  end

  return list
end

-- does the game look for herbs or ore on the minimap right now?
local function Finding(spell)
  local name = spell and GetSpellInfo(spell)

  for index = 1, name and GetNumTrackingTypes and GetNumTrackingTypes() or 0 do
    local what, _, on = GetTrackingInfo(index)

    if what == name then
      return on and true or false
    end
  end

  return false
end

local function Cast(spell)
  local name = Known(spell)

  return name and "/cast " .. name or nil
end

-- what a left-click casts. nil: it opens a page instead.
local function First(one)
  if one.does == "farm" then
    return nil
  elseif one.does then
    return Cast(one[2])
  end

  return not BN.CanTrade() and Cast(one[2]) or nil
end

-- and a right-click: what belongs to it, or the game's own window for the recipes
local function Second(one)
  if one.other then
    return Cast(one.other)
  end

  return not one.does and Cast(one[2]) or nil
end

local function Click(one, which)
  if which == "RightButton" then
    if one.farm and one.does == "find" then
      BN.OpenPage("farm")
    end
  elseif one.does == "farm" then
    BN.OpenPage("farm")
  elseif not one.does and BN.CanTrade() then
    BN.ShowTrade(one[1])
  end

  BN.Changed()
end

local function About(one)
  local skill = Ranks()[Title(one)]
  local words = skill and skill[2] > 0 and BN.Speak("You're at %d of %d.", skill[1], skill[2]) .. "\n\n" or ""

  if one.does == "find" then
    words = words .. BN.Speak("Click: %s, on or off.", GetSpellInfo(one[2]) or "") .. "\n" .. BN.Tongue("Right-click: Moo's Farm, where they grow.")
  elseif one.does == "farm" then
    words = words .. BN.Tongue("Click: Moo's Farm, where to get it.")
  elseif one.does then
    words = words .. BN.Tongue(one[1] == "fishing" and "Click: throws out your line." or "Click: begins with it.")
  else
    words = words .. BN.Tongue(BN.CanTrade() and "Click: your recipes, what they cost and what they bring." or "Click: your recipes.") .. "\n" ..
      (one.other and BN.Speak("Right-click: %s.", GetSpellInfo(one.other) or "") or BN.Tongue("Right-click: the game's own window."))
  end

  return words .. (InCombatLockdown() and "\n\n" .. UI.EMBER .. BN.Tongue("The game doesn't let this bar cast anything during a fight.") .. "|r" or "")
end

-- which profession the game has open right now
local function Opened()
  local frame = _G.TradeSkillFrame

  return type(frame) == "table" and frame:IsShown() and GetTradeSkillLine and GetTradeSkillLine() or nil
end

-- one: a line of the list. more: the tab isn't for the profession, but for what it does with a thing in your bags
local function Tab(one, more)
  local spell = more or one[2]
  local tab = UI.Button(bar.body, "", 0, 0, SIZE, function(_, which)
    if not more then
      Click(one, which)
    elseif more == 13262 and which == "RightButton" then
      BN.Dusting.Toggle()
    end
  end, "quiet", SIZE)

  tab:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  tab.icon = UI.Icon(tab, 3, -3, SIZE - 6, "ARTWORK")
  tab.icon:SetTexture(more and select(3, GetSpellInfo(more)) or ICONS .. one[3])
  UI.Signs(tab, { icon = more and select(3, GetSpellInfo(more)) or ICONS .. one[3], nil, more and GOLD[1] or one[4], more and GOLD[2] or one[5], more and GOLD[3] or one[6], more and GetSpellInfo(more) or
    Title(one) }, { tab.icon })
  -- a golden line below what's open or on
  tab.under = tab:CreateTexture(nil, "OVERLAY")
  MooSkin.Fill(tab.under, "gold")
  tab.under:SetPoint("BOTTOMLEFT", 6, 0)
  tab.under:SetPoint("BOTTOMRIGHT", -6, 0)
  tab.under:SetWidth(1)
  tab.under:SetHeight(2)
  UI.Tip(tab, function() return more and GetSpellInfo(more) or Title(one) end, function()
    return more and BN.Tongue(more == 13262 and "Click here, then on the thing in your bags that you want to take apart. It's gone for good.\nRight-click: all of it with one key, one thing after the other." or
      "Click here, then on a stack of five in your bags.") or About(one)
  end)
  UI.Cover(tab, function() return more and Cast(more) or not more and First(one) or nil end, function(which)
    if not more then
      Click(one, which)
    end
  end, function() return not more and Second(one) or nil end)

  function tab:Draw()
    local name = GetSpellInfo(spell)
    local on = not more and (one.does == "find" and Finding(one[2]) or not one.does and (Opened() == Title(one) or Opened() == name or BN.TradeShown(one[1])) or one.other and Finding(one.other)) or false

    self:Look(on and "tabon" or "quiet")
    UI.Show(self.under, on)
    self:Say("", on and 1 or 0.9, on and 0.83 or 0.86, on and 0.45 or 0.92)
  end

  return tab
end

-- the tabs of all professions that you have. They change when you learn one, or forget one.
local function Fill()
  local key = ""
  local list = {}

  for _, trade in ipairs(Trades.Mine()) do
    local one = trade.one

    all[one[1]] = all[one[1]] or Tab(one)
    list[#list + 1] = all[one[1]]
    key = key .. one[1] .. ";"

    if one.more and Known(one.more) then
      all[one.more] = all[one.more] or Tab(one, one.more)
      list[#list + 1] = all[one.more]
      key = key .. one.more .. ";"
    end
  end

  if key ~= bar.key then
    bar.key = key

    for _, tab in pairs(all) do
      tab:Hide()
    end

    for _, tab in ipairs(list) do
      tab:Show()
    end

    bar.tabs = list
    bar:Arrange()
  end
end

function Trades.Set(on)
  BN.opt.tradebar = on and true or false
  BN.Changed()
end

local function Build()
  bar = UI.Strip({ name = "BullNecessitiesTrades", place = "trades", old = 0, y = -205, size = SIZE, way = "tradeway", fold = "tradefold", art = "HatCrafts", wide = 20, short = "Pro", title = "Professions", words =
    "A tab for every profession that you have. Drag the bar by any part of it. Click: opens the page with all of them.", click = function() BN.OpenPage("crafts") end, hide = function()
    Trades.Set(false)
    BN.Say("The bar with your professions is hidden. /bull tradebar brings it back, or the settings.")
  end, hint = "Right-click: hides the whole bar. /bull tradebar brings it back." })
end

function Trades.Frame()
  return bar
end

local function Draw()
  if bar and bar:IsShown() and not bar.folded then
    for _, tab in ipairs(bar.tabs) do
      tab:Draw()
    end

    bar:Settle()
  end
end

BN.Start(function()
  BN.View(function()
    if BN.opt.tradebar and not bar then
      Build()
    end

    if bar then
      UI.Show(bar, BN.opt.tradebar)

      if BN.opt.tradebar then
        Fill()
        Draw()
      end
    end
  end)

  -- the game's windows open and close without telling
  BN.Every(1, Draw)

  for _, event in ipairs({ "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "MINIMAP_UPDATE_TRACKING" }) do
    BN.On(event, function()
      if BN.opt.tradebar then
        BN.Changed()
      end
    end)
  end

  -- whoever has a profession hears once that there is such a bar
  BN.After(20, function()
    if not BN.db.knowsTrades and not BN.opt.first and not BN.opt.tradebar and Trades.Mine()[1] then
      BN.db.knowsTrades = true
      BN.Say("New: a small bar with all of your professions. /bull tradebar shows it, or its tick in the settings.")
    end
  end)
end)
