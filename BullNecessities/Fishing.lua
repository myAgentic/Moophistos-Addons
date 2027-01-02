-- Fishing with one key. A press throws out the line, and while it's out the same key is a right-click: with the mouse on the bobber it reels in. Both are presses of yours. Nothing here fishes by itself, and nothing tells
-- you that a fish bites: you hear the splash and see the bobber go down. A player's wish.
--
-- The game doesn't let an addon click on something in the world, and it has no way to reel in without the mouse. That's why the mouse has to be on the bobber. What a key does can't be changed during a fight, and nothing is
-- cast then either.
--
-- It also counts what comes out of the water, however you fish: for this session and for good, for each zone.

local _, BN = ...

local format, match = string.format, string.match
local max = math.max

local SPELL = 7620                      -- Fishing
local BUTTON = "BullNecessitiesFish"    -- the button that throws out the line, for a key
local ACTION = "CLICK " .. BUTTON .. ":LeftButton"
local REEL = "TURNORACTION"             -- what the right mouse button does in the world, in the game's own words
local BEGINS = 0.8                      -- seconds until one can see that the server has begun with it
local OURS = 40                         -- so long after a press of the key a catch is taken by itself: a line is out for 20 to 30 seconds
local PAUSE = 30                        -- a longer break between two casts doesn't count as time that you've fished
local CALM = 6                          -- seconds until the same words come again
local MAIN, OFF = 16, 17                -- the two hands
local TRIES = 2                         -- so often it tries a lure that does nothing
-- fishing poles and how much they add, for the best one in your bags
local POLES = { [6256] = 0, [45120] = 0, [12225] = 3, [6365] = 5, [6366] = 15, [6367] = 20, [25978] = 20, [19022] = 25, [45858] = 25, [44050] = 30, [45991] = 30, [45992] = 30, [19970] = 40 }
-- lures: { number, how much it adds, the skill that it needs }, the best one first
local LURES = { { 34861, 100, 100 }, { 46006, 100, 100 }, { 6533, 100, 100 }, { 7307, 75, 100 }, { 6532, 75, 100 }, { 6811, 50, 50 }, { 6530, 50, 50 }, { 6529, 25, 1 } }

local Fishing = {}

BN.Fishing = Fishing

local button, owner                     -- what the key clicks, and what the other meaning of the key belongs to
local line                              -- the line that's out: { from, till }
local pressed = -99                     -- when the key has thrown it out last
local tried = {}                        -- a lure -> how often it was used without an effect
local session                           -- what has been counted since the login, or since you began anew
local lastAt                            -- until when the time has been counted
local open                              -- the loot window with a catch: its place -> { id, link, count }
local swapped = false                   -- the key is a right-click now
local rank                              -- your skill when it was looked at last
local said = {}
local last                              -- what you caught last: { link, icon, count }

local function Say(text, ...)
  if GetTime() - (said[text] or -99) >= CALM then
    said[text] = GetTime()
    BN.Say(text, ...)
  end
end

-- Counting: casts, caught, away = it got away, early = reeled in before anything was on the hook, time, points = of skill, items = number of a thing -> how many

local function New()
  return { casts = 0, caught = 0, away = 0, early = 0, time = 0, points = 0, items = {}, zones = {} }
end

-- what's saved can come from a file that somebody has changed
local function Whole(one)
  for name, empty in pairs(New()) do
    if type(one[name]) ~= type(empty) then
      one[name] = empty
    end
  end

  return one
end

local function Life()
  return Whole(BN.Under(BN.me, "fishing"))
end

local function Session()
  session = session or New()

  return session
end

local function Zone(one)
  return Whole(BN.Under(one.zones, GetRealZoneText() or "?"))
end

local function Count(what, more, id)
  for _, one in ipairs({ Session(), Life() }) do
    for _, place in ipairs({ one, Zone(one) }) do
      if id then
        place.items[id] = (tonumber(place.items[id]) or 0) + more
      else
        place[what] = place[what] + more
      end
    end
  end
end

-- what has been counted. always: for good, or only this session. zone: its name, or nil for all of them
function Fishing.Count(always, zone)
  local one = always and Life() or Session()

  if not zone then
    return one
  end

  return type(one.zones[zone]) == "table" and Whole(one.zones[zone]) or New()
end

function Fishing.Zones(always)
  local list = {}

  for name in pairs((always and Life() or Session()).zones) do
    list[#list + 1] = name
  end

  table.sort(list)

  return list
end

-- begins a new session. What counts for good stays.
function Fishing.Anew()
  session, lastAt, last = New(), line and GetTime() or nil, nil
  BN.Changed()
end

-- What one of them is worth: at the auction house, or at a vendor when that's more
function Fishing.Worth(id)
  local _, link, _, _, _, _, _, _, _, _, price = GetItemInfo(id)

  return max(link and tonumber((BN.Worth(link))) or 0, price or 0)
end

-- The list of things: { id, name, icon, link, quality, count, worth }, the most first. And how many things, how many of them are gray, and what all of it is worth.
function Fishing.Things(one)
  local names, list = BN.Under(BN.db, "fishnames"), {}
  local all, junk, worth = 0, 0, 0

  for id, count in pairs(one.items) do
    local name, link, quality, _, _, _, _, _, _, icon = GetItemInfo(id)
    local known = type(names[id]) == "table" and names[id] or {}
    local item = { id = id, name = name or known[1] or "?", quality = quality or known[2] or 1, icon = icon or known[3], link = link, count = tonumber(count) or 0 }

    item.worth = Fishing.Worth(id) * item.count
    list[#list + 1] = item
    all, worth = all + item.count, worth + item.worth
    junk = junk + (item.quality == 0 and item.count or 0)
  end

  table.sort(list, function(a, b)
    if a.count ~= b.count then
      return a.count > b.count
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.id < b.id
  end)

  return list, all, junk, worth
end

-- catches in an hour, or nil as long as that says nothing yet
function Fishing.Hourly(one)
  return one.time >= 60 and one.caught > 0 and one.caught * 3600 / one.time or nil
end

function Fishing.Last()
  return last
end

-- Your skill: rank, what gear and lure add, the highest that you can have right now. nil: not learned.
function Fishing.Skill()
  local skill = GetSpellInfo(SPELL)

  for index = 1, GetNumSkillLines() or 0 do
    local name, header, _, now, more, gear, top = GetSkillLineInfo(index)

    if name == skill and not header then
      return now or 0, (more or 0) + (gear or 0), top or 0
    end
  end
end

-- The pole, the weapons and the lure

local function Number(link)
  return tonumber(match(link or "", "item:(%d+)"))
end

local function IsPole(link)
  return link and (POLES[Number(link) or 0] or select(7, GetItemInfo(link)) == "Fishing Poles") and true or false
end

function Fishing.Holding()
  return IsPole(GetInventoryItemLink("player", MAIN))
end

-- the best pole in your bags
local function Pole()
  local best, most

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if IsPole(link) then
        local adds = POLES[Number(link)] or 1

        if not best or adds > most then
          best, most = link, adds
        end
      end
    end
  end

  return best
end

-- Would a weapon in your hands not go on again? After a prestige one can wear things that are far above one's level.
local function Stuck()
  for slot = MAIN, OFF do
    local link = GetInventoryItemLink("player", slot)

    if link and (select(5, GetItemInfo(link)) or 0) > UnitLevel("player") then
      return link
    end
  end
end

local function PutOn(pole)
  BN.me.fishhands = { GetInventoryItemLink("player", MAIN) or false, GetInventoryItemLink("player", OFF) or false }
  BN.GearLock.Move({ { pole, MAIN } })
end

-- the weapons that were in your hands before the pole, when there are some
function Fishing.Weapons()
  local hands = BN.me.fishhands

  return Fishing.Holding() and type(hands) == "table" and (hands[1] or hands[2]) and hands or nil
end

function Fishing.Back()
  local hands, steps = Fishing.Weapons(), {}

  if not hands then
    return
  elseif InCombatLockdown() then
    return BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
  end

  for index, slot in ipairs({ MAIN, OFF }) do
    if hands[index] then
      steps[#steps + 1] = { hands[index], slot }
    end
  end

  BN.GearLock.Move(steps, function(all)
    if all then
      BN.me.fishhands = nil
    else
      BN.Say("Not all of your weapons are back in your hands. Please look into your bags.")
    end

    BN.Changed()
  end)
end

-- the best lure in your bags that your skill is enough for
local function Lure()
  local skill = Fishing.Skill() or 0

  for _, one in ipairs(LURES) do
    if skill >= one[3] and (tried[one[1]] or 0) < TRIES and (GetItemCount(one[1]) or 0) > 0 then
      return one[1]
    end
  end
end

-- One press

function Fishing.Known()
  local name = GetSpellInfo(SPELL)

  return name and GetSpellInfo(name) and name or nil
end

-- is the line out? Then since when and until when
function Fishing.Line()
  return line and line.from, line and line.till
end

-- is your key a right-click right now? Then there's something to stop, see Switch.lua.
function Fishing.Taken()
  return swapped or line ~= nil
end

-- is the mouse on the bobber? The game's tooltip has its name then.
function Fishing.Over()
  local words = line and GameTooltip:IsShown() and GameTooltipTextLeft1 and GameTooltipTextLeft1:GetText()

  return words == "Fishing Bobber"
end

-- What a press does right now: "pole" and the pole, "lure" or "cast" and the macro for it, or nil. quiet: without a word, for a button that only wants to know it
function Fishing.Next(quiet)
  if InCombatLockdown() or line or UnitCastingInfo("player") or UnitChannelInfo("player") or GetTime() - pressed < BEGINS then
    return nil
  end

  local name = Fishing.Known()

  if not name then
    if not quiet then
      Say("This character hasn't learned Fishing. A fishing trainer teaches it.")
    end

    return nil
  end

  if Fishing.Holding() then
    local lure = BN.opt.fishlure and not GetWeaponEnchantInfo() and Lure()

    if lure then
      return "lure", format("/use item:%d\n/use %d", lure, MAIN), lure
    end
  elseif BN.opt.fishpole then
    local pole = Pole()

    if pole and BN.GearLock.On() then
      if not quiet then
        Say("Your gear is locked, so I don't put on your fishing pole. Put it on yourself, or open the lock.")
      end
    elseif pole and Stuck() then
      if not quiet then
        Say("I don't put on your fishing pole: you couldn't put %s on again at your level.", Stuck())
      end
    elseif pole then
      return "pole", pole
    end
  end

  return "cast", "/cast " .. name
end

-- after a press
function Fishing.Pressed(kind, what, lure)
  pressed = GetTime()

  if kind == "pole" then
    PutOn(what)
  elseif kind == "lure" then
    tried[lure] = (tried[lure] or 0) + 1
  end

  BN.After(BEGINS, BN.Changed)
end

-- The key. What it's bound to throws out the line. As long as that's out it's a right-click.

function Fishing.Keys()
  return { GetBindingKey(ACTION) }
end

-- the key in words, or nil
function Fishing.Key()
  local key = Fishing.Keys()[1]

  return key and (GetBindingText and GetBindingText(key, "KEY_") or key) or nil
end

-- Gives the key its meaning. Never while a mouse button or the key itself turns the camera: the game would wait forever for the end of that.
local function Swap()
  local want = line ~= nil

  if want == swapped or not owner or InCombatLockdown() or IsMouselooking() then
    return
  end

  swapped = want
  ClearOverrideBindings(owner)

  if want then
    for _, key in ipairs(Fishing.Keys()) do
      SetOverrideBinding(owner, true, key, REEL)
    end
  end
end

-- gives it a key, or takes it away: nil
function Fishing.Bind(key)
  if InCombatLockdown() then
    return false
  end

  for _, old in ipairs(Fishing.Keys()) do
    SetBinding(old)
  end

  if key then
    SetBinding(key, ACTION)
  end

  SaveBindings(GetCurrentBindingSet())

  if swapped then
    ClearOverrideBindings(owner)
    swapped = false
  end

  BN.Changed()

  return true
end

local function Prepare()
  if button or InCombatLockdown() then
    return
  end

  owner = CreateFrame("Frame", nil, UIParent)
  button = CreateFrame("Button", BUTTON, UIParent, "SecureActionButtonTemplate")
  button:SetAttribute("type", "macro")
  button:SetAttribute("macrotext", "")
  button:RegisterForClicks("AnyUp")
  button:SetScript("PreClick", function(self)
    if InCombatLockdown() then
      return BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
    end

    local kind, what, lure

    BN.Safe(function() kind, what, lure = Fishing.Next() end)
    self:SetAttribute("macrotext", kind and kind ~= "pole" and what or "")

    if kind then
      BN.Safe(function() Fishing.Pressed(kind, what, lure) end)
    end
  end)
  button:SetScript("PostClick", function(self)
    if not InCombatLockdown() then
      self:SetAttribute("macrotext", "")
    end
  end)
end

-- What the game says

local function Time()
  local now = GetTime()

  if lastAt and now - lastAt <= PAUSE then
    Count("time", now - lastAt)
  end

  lastAt = now
end

local function Ended()
  if line then
    Time()
    line = nil
    Swap()
    BN.Changed()
  end
end

BN.On("UNIT_SPELLCAST_CHANNEL_START", function(unit, spell)
  if unit ~= "player" or not BN.ready or spell ~= GetSpellInfo(SPELL) then
    return
  end

  local _, _, _, _, from, till = UnitChannelInfo("player")

  Time()
  line = { from = from and from / 1000 or GetTime(), till = till and till / 1000 or GetTime() + 30 }
  Count("casts", 1)
  Swap()
  BN.Changed()
end)

BN.On("UNIT_SPELLCAST_CHANNEL_STOP", function(unit)
  if unit == "player" then
    Ended()
  end
end)

local function Trouble(text)
  if not BN.ready or not lastAt or GetTime() - lastAt > PAUSE or not text then
    return
  elseif text == ERR_FISH_ESCAPED then
    Count("away", 1)
    BN.Changed()
  elseif text == ERR_FISH_NOT_HOOKED then
    Count("early", 1)
    BN.Changed()
  end
end

BN.On("UI_ERROR_MESSAGE", Trouble)
BN.On("UI_INFO_MESSAGE", Trouble)

BN.On("LOOT_OPENED", function()
  open = nil

  if not BN.ready or not (IsFishingLoot and IsFishingLoot()) then
    return
  end

  open = {}
  Count("caught", 1)

  for slot = 1, GetNumLootItems() or 0 do
    local link = GetLootSlotLink(slot)
    local id = Number(link)

    if id then
      local icon, name, count, quality = GetLootSlotInfo(slot)

      open[slot] = { id = id, link = link, icon = icon, count = max(1, count or 1) }
      BN.Under(BN.db, "fishnames")[id] = { name, quality, icon }
    end
  end

  -- without the game's own auto loot, too, but only what your key has caught
  if BN.opt.fishloot and GetTime() - pressed < OURS then
    for slot = GetNumLootItems() or 0, 1, -1 do
      LootSlot(slot)
    end
  end

  BN.Changed()
end)

-- only what has really gone into your bags counts
BN.On("LOOT_SLOT_CLEARED", function(slot)
  local one = open and open[slot]

  if one then
    open[slot] = nil
    last = one
    Count("items", one.count, one.id)
    BN.Changed()
  end
end)

BN.On("LOOT_CLOSED", function()
  open = nil
end)

-- a point of skill that came while you were fishing
BN.On("SKILL_LINES_CHANGED", function()
  if BN.ready then
    local now = Fishing.Skill()

    if now and rank and now > rank and lastAt and GetTime() - lastAt <= PAUSE then
      Count("points", now - rank)
      BN.Changed()
    end

    rank = now or rank
  end
end)

-- the lure works, so the next one may be used again when it's gone
BN.On("UNIT_INVENTORY_CHANGED", function(unit)
  if unit == "player" and next(tried) and GetWeaponEnchantInfo() then
    tried = {}
  end
end)

BN.Start(function()
  rank = Fishing.Skill()
  Prepare()
  BN.On("PLAYER_REGEN_ENABLED", function()
    Prepare()
    Swap()
  end)
  -- a fight begins: your key is your own again. This comes right before the game shuts the keys.
  BN.On("PLAYER_REGEN_DISABLED", function()
    if swapped and not InCombatLockdown() and not IsMouselooking() then
      ClearOverrideBindings(owner)
      swapped = false
    end
  end)
  BN.Every(0.1, function()
    -- the end of a line can get lost, for example on a loading screen
    if line and not UnitChannelInfo("player") then
      Ended()
    end

    if swapped ~= (line ~= nil) then
      Swap()
    end
  end)
end)
