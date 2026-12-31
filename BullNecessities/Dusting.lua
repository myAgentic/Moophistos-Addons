-- One key for disenchanting: each press does the next thing in your bags, until nothing is left. It works right after the login without opening anything, keeps its settings, and never stops at one thing: what didn't
-- work goes behind the others, and what can't be disenchanted at all isn't tried again. A player's wish.
--
-- The game wants a key press or click of yours for each piece, and it only takes that from a button of its own kind. So there's one that nobody sees, and right before it does something it gets told what's next. During a
-- fight the game doesn't allow that, so then it does nothing.
--
-- What stays: what's better than yours, a new affix, what sells for much more, what binds when it's equipped and what has come by mail or from a vendor (each with a tick), equipment sets, and tomes of Echoes that you haven't
-- learned. A click in its window (ViewDusting.lua) decides differently for one thing.

local _, BN = ...

local format, match = string.format, string.match

local SPELL = 13262                     -- Disenchant
local BUTTON = "BullNecessitiesDust"    -- the button, for a key or a macro: /click BullNecessitiesDust
local LOW, HIGH = 2, 4                  -- green and purple
local BEGINS = 0.6                      -- seconds until one can see that the server has begun with it
local LOOTS = 8                         -- so long after a press what comes out of it is taken by itself
local CALM = 6                          -- seconds until it says once more that nothing is left
-- worn, but nothing that becomes dust
local NOT = { [""] = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_AMMO = true }

local Dusting = {}

BN.Dusting = Dusting

local button                            -- the one that does it
local pressed                           -- what the last press was for: { place, id, name, at }
local lastTry = {}                      -- "bag:slot:link" -> when that was. What has been tried goes behind what hasn't.
local saidAt = -99
local tomes                             -- the name of a tome's Echo -> the Echo, for this class

-- how good this character is at Enchanting
local function Rank()
  local skill = GetSpellInfo(7411)

  for index = 1, GetNumSkillLines() or 0 do
    local name, _, _, rank = GetSkillLineInfo(index)

    if name == skill then
      return rank or 0
    end
  end

  return 0
end

-- what you've decided for single things: the number of an item -> "go" or "stay"
local function Choices()
  return BN.Under(BN.me, "dusting")
end

function Dusting.Choose(id, what)
  Choices()[id] = what

  if what == "go" then
    -- your word counts more than what the game has said once
    BN.Under(BN.db, "nodust")[id] = nil
    BN.Under(BN.me, "dustrank")[id] = nil
  end

  BN.Changed()
end

function Dusting.Choice(id)
  return Choices()[id]
end

-- Tomes. The one of an Echo that this character hasn't learned stays, and so does one that another character of yours has in its build.

local function Tomes()
  if not tomes then
    tomes = {}

    for _, echo in ipairs(BN.Echoes.All(BN.class).list or {}) do
      if echo.tome then
        tomes[echo.name] = echo
      end
    end

    -- as long as the game hasn't told the names there are none
    if not next(tomes) then
      tomes = nil
    end
  end

  return tomes or {}
end

-- why a tome stays, or nil
local function TomeStays(echo)
  local mine = Tomes()[echo]

  if not mine then
    return "for another class"
  end

  local known, sure = BN.Echoes.Unlocked(mine)

  if not known or not sure then
    return "you don't know that Echo yet"
  end

  for key, one in pairs(BN.db.characters) do
    local build = type(one) == "table" and one.build and one.class == BN.class and key ~= BN.name .. "-" .. GetRealmName() and BN.BuildById(one.build)

    for _, wish in ipairs(build and build.echoes or {}) do
      if wish.g == mine.group then
        return format("%s may need it", match(key, "^[^-]+") or key)
      end
    end
  end
end

local function InSet(id)
  for index = 1, GetNumEquipmentSets and GetNumEquipmentSets() or 0 do
    for _, item in pairs(GetEquipmentSetItemIDs(GetEquipmentSetInfo(index)) or {}) do
      if item == id then
        return true
      end
    end
  end

  return false
end

local GOOD = { better = "better than yours", affix = "new affix", auction = "sells for much more" }

-- Why a thing in the bags stays, in words, or nil when it goes
local function Why(id, link, name, quality, place, bag, slot, never)
  local choice, echo = Choices()[id], match(name, "^Tome of Echo: (.+)$")

  if BN.Under(BN.db, "nodust")[id] then
    return "can't be disenchanted"
  elseif (BN.Under(BN.me, "dustrank")[id] or -1) >= Rank() then
    return "your Enchanting is too low"
  elseif choice then
    return choice == "stay" and "you keep it" or nil
  elseif BN.AutoOf(id) == "dust" then
    return nil
  elseif echo then
    return not BN.opt.dusttomes and "a tome" or TomeStays(echo)
  elseif quality > BN.opt.dustmost then
    return quality == 4 and "purple" or "blue"
  elseif not BN.InLevels(link, BN.opt.dustlow, BN.opt.dusthigh) then
    return "its item level"
  elseif InSet(id) then
    return "in an equipment set"
  elseif never and never[id] and not BN.Belt.IsSaved(id) then
    return "on your list Never"
  end

  local good = BN.Belt.Good(true)[id]

  if good then
    return GOOD[good] or good
  elseif BN.opt.dustyours and MooYours.Of(id) then
    return "by mail or bought"
  elseif BN.opt.dustboe and BN.Belt.IsBoE(bag, slot, link) then
    return "BoE, blue or better"
  end
end

-- Everything in your bags that could become dust: { bag, slot, place, id, link, name, icon, quality, level, why = why it stays }. What goes comes first, and of that the lowest item level.
function Dusting.List()
  local list, never = {}, BN.Belt.Never()

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)
      local id = tonumber(match(link or "", "item:(%d+)"))
      local name, _, quality, level, _, _, _, _, place, icon = GetItemInfo(link or 0)

      if id and name and quality and quality >= LOW and quality <= HIGH and (not NOT[place or ""] or match(name, "^Tome of Echo: ")) then
        list[#list + 1] = { bag = bag, slot = slot, place = format("%d:%d:%s", bag, slot, link), id = id, link = link, name = name, icon = icon, quality = quality, level = level or 0,
          why = Why(id, link, name, quality, place, bag, slot, never), locked = select(3, GetContainerItemInfo(bag, slot)) }
      end
    end
  end

  table.sort(list, function(a, b)
    if (a.why == nil) ~= (b.why == nil) then
      return a.why == nil
    end

    local one, two = lastTry[a.place] or 0, lastTry[b.place] or 0

    if a.why == nil and one ~= two then
      return one < two
    elseif a.level ~= b.level then
      return a.level < b.level
    elseif a.bag ~= b.bag then
      return a.bag < b.bag
    end

    return a.slot < b.slot
  end)

  return list
end

-- the next one, and how many there are
function Dusting.Next()
  local list, next, count = Dusting.List(), nil, 0

  for _, one in ipairs(list) do
    if not one.why then
      count = count + 1
      next = next or not one.locked and one or nil
    end
  end

  return next, count, #list
end

-- One press

local function Busy()
  return UnitCastingInfo("player") or UnitChannelInfo("player") or pressed and GetTime() - pressed.at < BEGINS
end

local function Say(text, ...)
  if GetTime() - saidAt >= CALM then
    saidAt = GetTime()
    BN.Say(text, ...)
  end
end

-- what comes out of it goes into the bags, also without the game's own auto loot
local function Take()
  for slot = GetNumLootItems() or 0, 1, -1 do
    LootSlot(slot)
  end
end

-- The macro for a press, or nil when there's nothing to do. quiet: without a word, for a button that only wants to know it.
function Dusting.Macro(quiet)
  if InCombatLockdown() or Busy() then
    return nil
  elseif (GetNumLootItems() or 0) > 0 then
    if not quiet then
      Take()
    end

    return nil
  elseif not BN.Dust.Can() then
    if not quiet then
      Say("This character hasn't learned Enchanting.")
    end

    return nil
  elseif not BN.opt.dustseen then
    -- the very first time you see what's going to happen
    if not quiet then
      Dusting.Open()
      Say("Please look at this list once: what's green goes, one thing with each press. Then click on the button below it, and from then on your key does it.")
    end

    return nil
  end

  local one, count, all = Dusting.Next()

  if not one then
    if not quiet then
      Say(all > 0 and "Nothing left to disenchant. %s in your bags, and /bull dust says why." or "Nothing left to disenchant.", all == 1 and "1 thing stays" or format("%d things stay", all))
    end

    return nil
  end

  return format("/cast %s\n/use %d %d", GetSpellInfo(SPELL), one.bag, one.slot), one, count
end

function Dusting.Pressed(one, count)
  pressed = { place = one.place, id = one.id, name = one.name, at = GetTime() }
  lastTry[one.place] = GetTime()

  if UIErrorsFrame then
    UIErrorsFrame:AddMessage(BN.Speak("Disenchant %s, %d left", one.name, count - 1), 0.75, 0.6, 1)
  end

  BN.After(0.6, BN.Changed)
end

local function Prepare()
  if button or InCombatLockdown() then
    return
  end

  button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
  button:SetAttribute("type", "macro")
  button:SetAttribute("macrotext", "")
  button:RegisterForClicks("AnyUp")
  button:SetScript("PreClick", function(self)
    if InCombatLockdown() then
      return BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
    end

    local text, one, count

    BN.Safe(function() text, one, count = Dusting.Macro() end)
    self:SetAttribute("macrotext", text or "")

    if text then
      Dusting.Pressed(one, count)
    end
  end)
  button:SetScript("PostClick", function(self)
    if not InCombatLockdown() then
      self:SetAttribute("macrotext", "")
    end
  end)
end

function Dusting.Button()
  return button
end

-- the key that it has, in words, or nil
function Dusting.Key()
  local bound = GetBindingKey("CLICK " .. BUTTON .. ":LeftButton")

  return bound and (GetBindingText and GetBindingText(bound, "KEY_") or bound) or nil
end

-- gives it a key, or takes it away: nil
function Dusting.Bind(key)
  if InCombatLockdown() then
    return false
  end

  for _, old in ipairs({ GetBindingKey("CLICK " .. BUTTON .. ":LeftButton") }) do
    SetBinding(old)
  end

  if key then
    SetBinding(key, "CLICK " .. BUTTON .. ":LeftButton")
  end

  SaveBindings(GetCurrentBindingSet())
  BN.Changed()

  return true
end

function Dusting.PutMacro()
  BN.PutMacro("Moo Dust", "/click " .. BUTTON, "inv_enchant_disenchant")
end

BN.On("LOOT_OPENED", function()
  if pressed and GetTime() - pressed.at < LOOTS then
    Take()
  end
end)

BN.On("UI_ERROR_MESSAGE", function(text)
  if not pressed or GetTime() - pressed.at > 4 then
    return
  elseif text == SPELL_FAILED_CANT_BE_DISENCHANTED then
    BN.Under(BN.db, "nodust")[pressed.id] = true
    BN.Say("%s can't be disenchanted. I leave it out from now on.", pressed.name)
    pressed = nil
    BN.Changed()
  elseif text == SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL then
    BN.Under(BN.me, "dustrank")[pressed.id] = Rank()
    BN.Say("Your Enchanting isn't high enough for %s. I leave it out until it's higher.", pressed.name)
    pressed = nil
    BN.Changed()
  end
end)

BN.Start(function()
  Prepare()
  BN.On("PLAYER_REGEN_ENABLED", Prepare)
end)
