-- One key for milling and one for prospecting: each press takes five of the next herb or ore that has a tick, until nothing is left. No macro with a long list of names, no stack that's too small, and nothing that has to be
-- dragged in one by one (a player's wish, December 31). The game wants a key press or click of yours for each one, and only takes that from a button of its own kind, so there's one that nobody sees for each of the two.
-- During a fight it does nothing. The window with the ticks is in ViewGrinding.lua, the same idea for disenchanting in Dusting.lua.

local _, BN = ...

local format, match = string.format, string.match

local FIVE = 5                          -- so many of a kind it takes at once, and they have to lie in one stack
local BEGINS = 0.6                      -- seconds until one can see that the server has begun with it
local LOOTS = 6                         -- so long after a press what comes out of it is taken by itself
local CALM = 5                          -- seconds until it says the same once more
local MANY = 4                          -- presses that your bags have to be good for before the chat says that there's a key
local RESTS = 3                         -- seconds after a change in your bags until it looks

-- what can be milled or prospected, and the skill that it takes: { item, skill, its English name as long as the game doesn't know it }
local HERBS = { { 2447, 1, "Peacebloom" }, { 765, 1, "Silverleaf" }, { 2449, 1, "Earthroot" }, { 785, 1, "Mageroyal" }, { 2450, 25, "Briarthorn" }, { 2452, 25, "Swiftthistle" }, { 2453, 25, "Bruiseweed" }, { 3820, 25, "Stranglekelp" },
  { 3355, 75, "Wild Steelbloom" }, { 3369, 75, "Grave Moss" }, { 3356, 75, "Kingsblood" }, { 3357, 75, "Liferoot" }, { 3818, 125, "Fadeleaf" }, { 3821, 125, "Goldthorn" }, { 3358, 125, "Khadgar's Whisker" },
  { 3819, 125, "Wintersbite" }, { 4625, 175, "Firebloom" }, { 8831, 175, "Purple Lotus" }, { 8836, 175, "Arthas' Tears" }, { 8838, 175, "Sungrass" }, { 8839, 175, "Blindweed" }, { 8845, 175, "Ghost Mushroom" },
  { 8846, 175, "Gromsblood" }, { 13464, 225, "Golden Sansam" }, { 13463, 225, "Dreamfoil" }, { 13465, 225, "Mountain Silversage" }, { 13466, 225, "Sorrowmoss" }, { 13467, 225, "Icecap" }, { 22785, 275, "Felweed" },
  { 22786, 275, "Dreaming Glory" }, { 22787, 275, "Ragveil" }, { 22789, 275, "Terocone" }, { 22790, 275, "Ancient Lichen" }, { 22791, 275, "Netherbloom" }, { 22792, 275, "Nightmare Vine" }, { 22793, 275, "Mana Thistle" },
  { 36901, 325, "Goldclover" }, { 37921, 325, "Deadnettle" }, { 36904, 325, "Tiger Lily" }, { 36907, 325, "Talandra's Rose" }, { 39969, 325, "Fire Seed" }, { 39970, 325, "Fire Leaf" }, { 36903, 325, "Adder's Tongue" },
  { 36905, 325, "Lichbloom" }, { 36906, 325, "Icethorn" } }
local ORES = { { 2770, 20, "Copper Ore" }, { 2771, 50, "Tin Ore" }, { 2772, 125, "Iron Ore" }, { 3858, 175, "Mithril Ore" }, { 10620, 250, "Thorium Ore" }, { 23424, 275, "Fel Iron Ore" }, { 23425, 325, "Adamantite Ore" },
  { 36909, 350, "Cobalt Ore" }, { 36912, 400, "Saronite Ore" }, { 36910, 450, "Titanium Ore" } }

local Grind = {}

BN.Grind = Grind

Grind.ORDER = { "mill", "prospect" }
Grind.KINDS = {
  mill = { spell = 51005, trade = 45357, button = "BullNecessitiesMill", macro = "Moo Mill", icon = "INV_Inscription_Tradeskill01", things = HERBS, title = "Milling", told = "One key can mill your herbs, five with each press. %s", page = "Mill herbs with one key", does = "Mill %s, %d left", none = "This character can't mill.",
    empty = "Nothing left to mill: five of a kind, with a tick.", go = "Mill 5 %s", five = "Mill the next five herbs" },
  prospect = { spell = 31252, trade = 25229, button = "BullNecessitiesProspect", macro = "Moo Prospect", icon = "INV_Misc_Gem_01", things = ORES, title = "Prospecting", told = "One key can prospect your ore, five with each press. %s", page = "Prospect ore with one key", does = "Prospect %s, %d left", none = "This character can't prospect.",
    empty = "Nothing left to prospect: five of a kind, with a tick.", go = "Prospect 5 %s", five = "Prospect the next five pieces of ore" },
}

local buttons = {}                      -- "mill" and "prospect" -> the button that does it
local pressed                           -- what the last press was for: { kind, id, at }
local saidAt = -99

local function Of(kind)
  return Grind.KINDS[kind]
end

function Grind.Can(kind)
  local name = GetSpellInfo(Of(kind).spell)

  return name ~= nil and GetSpellInfo(name) ~= nil
end

-- the one that this character can do, for whoever opens the window without a word
function Grind.Mine()
  return not Grind.Can("mill") and Grind.Can("prospect") and "prospect" or "mill"
end

local function Rank(kind)
  local skill = GetSpellInfo(Of(kind).trade)

  for index = 1, GetNumSkillLines() or 0 do
    local name, _, _, rank = GetSkillLineInfo(index)

    if name == skill then
      return rank or 0
    end
  end

  return 0
end

-- Your ticks: number of the item -> true or false. What has none goes, too, unless it's on the list of what never gets sold, because a contract or a quest wants it.
local function Ticks(kind)
  return BN.Under(BN.lists.grind, kind)
end

function Grind.Tick(kind, id, on)
  Ticks(kind)[id] = on and true or false
  BN.Changed()
end

function Grind.All(kind, on)
  for _, one in ipairs(Of(kind).things) do
    Ticks(kind)[one[1]] = on and true or false
  end

  BN.Changed()
end

-- All of them: { id, name, icon, skill, count = in your bags, stack = the smallest one with five or more, on, needs = true when your skill is too low, why }. What's in your bags comes first.
function Grind.List(kind)
  local list, by, rank, never = {}, {}, Rank(kind), BN.Belt.Never()

  for index, one in ipairs(Of(kind).things) do
    local tick, stays = Ticks(kind)[one[1]], never and never[one[1]] and true or false

    by[one[1]] = { id = one[1], name = GetItemInfo(one[1]) or one[3], icon = GetItemIcon(one[1]), skill = one[2], place = index, count = 0, stacks = 0, needs = rank < one[2], on = tick == nil and not stays or tick or false,
      why = tick == nil and stays and "on your list Never" or nil }
    list[index] = by[one[1]]
  end

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local one = by[tonumber(match(GetContainerItemLink(bag, slot) or "", "item:(%d+)")) or 0]

      if one then
        local _, count, locked = GetContainerItemInfo(bag, slot)

        count = count or 1
        one.count, one.stacks = one.count + count, one.stacks + 1

        if count >= FIVE then
          one.stack = (not one.stack or count < one.stack[3]) and not locked and { bag, slot, count } or one.stack
        else
          -- two that are too small can lie in one place
          one.small = one.small or {}
          one.small[#one.small + 1] = { bag, slot, count, locked }
        end
      end
    end
  end

  table.sort(list, function(a, b)
    if (a.count > 0) ~= (b.count > 0) then
      return a.count > 0
    end

    return a.place < b.place
  end)

  return list
end

-- the next one, and how many times it can still be done
function Grind.Next(kind)
  local next, times = nil, 0

  for _, one in ipairs(Grind.List(kind)) do
    if one.on and not one.needs then
      times = times + math.floor(one.count / FIVE)
      next = next or one.stack and one or nil
    end
  end

  return next, times
end

local function Busy()
  return UnitCastingInfo("player") or UnitChannelInfo("player") or pressed and GetTime() - pressed.at < BEGINS
end

local function Say(text, ...)
  if GetTime() - saidAt >= CALM then
    saidAt = GetTime()
    BN.Say(text, ...)
  end
end

local function Take()
  for slot = GetNumLootItems() or 0, 1, -1 do
    LootSlot(slot)
  end
end

-- What's left is five or more, but in stacks that are too small: puts two of them together. Returns true when it did.
local function Together(kind)
  for _, one in ipairs(Grind.List(kind)) do
    local a, b = one.small and one.small[1], one.small and one.small[2]

    if one.on and not one.needs and not one.stack and one.count >= FIVE and a and b and not a[4] and not b[4] and not CursorHasItem() then
      PickupContainerItem(b[1], b[2])
      PickupContainerItem(a[1], a[2])

      return true
    end
  end

  return false
end

-- The macro for a press, or nil when there's nothing to do. quiet: without a word, for a button that only wants to know it.
function Grind.Macro(kind, quiet)
  if InCombatLockdown() or Busy() then
    return nil
  elseif (GetNumLootItems() or 0) > 0 then
    if not quiet then
      Take()
    end

    return nil
  elseif not Grind.Can(kind) then
    if not quiet then
      Say(Of(kind).none)
    end

    return nil
  elseif not BN.opt.grindseen then
    -- the very first time you see what's going to happen
    if not quiet then
      Grind.Open(kind)
      Say("Please look at this list once: what has a tick goes, five with each press. Then click on the button below it, and from then on your key does it.")
    end

    return nil
  end

  local one, times = Grind.Next(kind)

  if not one then
    if not quiet and not Together(kind) then
      Say(Of(kind).empty)
    end

    return nil
  end

  return format("/cast %s\n/use %d %d", GetSpellInfo(Of(kind).spell), one.stack[1], one.stack[2]), one, times
end

function Grind.Pressed(kind, one, times)
  pressed = { kind = kind, id = one.id, at = GetTime() }

  if UIErrorsFrame then
    UIErrorsFrame:AddMessage(BN.Speak(Of(kind).does, one.name, times - 1), 0.75, 0.6, 1)
  end

  BN.After(0.6, BN.Changed)
end

local function Prepare()
  if buttons.mill or InCombatLockdown() then
    return
  end

  for _, kind in ipairs(Grind.ORDER) do
    local button = CreateFrame("Button", Of(kind).button, UIParent, "SecureActionButtonTemplate")

    buttons[kind] = button
    button:SetAttribute("type", "macro")
    button:SetAttribute("macrotext", "")
    button:RegisterForClicks("AnyUp")
    button:SetScript("PreClick", function(self)
      if InCombatLockdown() then
        return BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
      end

      local text, one, times

      BN.Safe(function() text, one, times = Grind.Macro(kind) end)
      self:SetAttribute("macrotext", text or "")

      if text then
        Grind.Pressed(kind, one, times)
      end
    end)
    button:SetScript("PostClick", function(self)
      if not InCombatLockdown() then
        self:SetAttribute("macrotext", "")
      end
    end)
  end
end

local function Action(kind)
  return "CLICK " .. Of(kind).button .. ":LeftButton"
end

-- the key that it has, in words, or nil
function Grind.Key(kind)
  local bound = GetBindingKey(Action(kind))

  return bound and (GetBindingText and GetBindingText(bound, "KEY_") or bound) or nil
end

-- gives it a key, or takes it away: nil
function Grind.Bind(kind, key)
  if InCombatLockdown() then
    return false
  end

  for _, old in ipairs({ GetBindingKey(Action(kind)) }) do
    SetBinding(old)
  end

  if key then
    SetBinding(key, Action(kind))
  end

  SaveBindings(GetCurrentBindingSet())
  BN.Changed()

  return true
end

function Grind.PutMacro(kind)
  BN.PutMacro(Of(kind).macro, "/click " .. Of(kind).button, Of(kind).icon)
end

-- Most people who ask for mass prospecting don't know that it's here. So whoever can do it, has a lot of it in the bags and has never said yes to the list reads it in the chat, once and never again.
local looks

local function Tell()
  looks = nil

  if BN.opt.grindtold or BN.opt.grindseen or BN.opt.first or InCombatLockdown() then
    return
  end

  for _, kind in ipairs(Grind.ORDER) do
    if Grind.Can(kind) and select(2, Grind.Next(kind)) >= MANY then
      BN.opt.grindtold = true

      return BN.Say(BN.Speak(Of(kind).told, BN.LinkTo.Dress(BN.LinkTo.Text(Of(kind).page))))
    end
  end
end

BN.On("BAG_UPDATE", function()
  if BN.ready and not looks and not BN.opt.grindtold and not BN.opt.grindseen then
    looks = BN.After(RESTS, Tell)
  end
end)

BN.On("LOOT_OPENED", function()
  if pressed and GetTime() - pressed.at < LOOTS then
    Take()
  end
end)

BN.Start(function()
  Prepare()
  BN.On("PLAYER_REGEN_ENABLED", Prepare)
end)
