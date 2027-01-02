-- One bag, the part behind the page (PageBag.lua): your bags, the game's bank, the Extended bank and Moo's Piggy Bank together (Moophisto's order, December 30, 2026). Here a stack goes from any of the
-- four to any other one, a new bag is put on although the old one still has things in it, and the bank steps aside before something else opens that wants to see your bags, like the auction house.

local _, TP = ...

local format, match = string.format, string.match

local PATIENCE = 6                      -- seconds until something that should have come counts as stuck
local LOOKS = 0.2                       -- seconds between two looks
local ANSWER = 1.6                      -- and until one can see that the server has put a bag on
local BREATH = 0.12                     -- between two things that are moved by hand

-- the four of them: name for the code, words, picture, who can take something out of there, and what Ebonhold calls it
TP.BAGPLACES = {
  { "bags", "Your bags", "INV_Misc_Bag_08", "What you carry. Shops, mail and auctions only see this." },
  { "bank", "Your bank", "INV_Misc_Bag_10", "Only this character. The game's own." },
  { "extended", "Extra bank", "INV_Misc_Bag_EnchantedMageweave", "Only this character. More room from Ebonhold.", "Ebonhold calls it the Extended bank." },
  { "warband", "Piggy Bank", "*PiggyIcon", "All of your characters share it.", "Ebonhold calls it the Warband bank." },
}

local OWN, BANKS = { 1, 2, 3, 4 }, { 5, 6, 7, 8, 9, 10, 11 }

local function Room(bag)
  local used, all = 0, GetContainerNumSlots(bag) or 0

  for slot = 1, all do
    used = used + (GetContainerItemLink(bag, slot) and 1 or 0)
  end

  return used, all
end

-- Moving

local relays = {}                       -- what goes from one bank to another one, by way of your bags: { key, name, count, to, till, before = { ["bag:slot"] = how many lay there } }

local function Spots(key)
  local spots = {}

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link and TP.Key(link) == key then
        spots[bag .. ":" .. slot] = select(2, GetContainerItemInfo(bag, slot)) or 1
      end
    end
  end

  return spots
end

local function Relay()
  for index = #relays, 1, -1 do
    local one, there = relays[index], nil

    for spot, count in pairs(Spots(one.key)) do
      there = there or count ~= (one.before[spot] or 0) and { spot, count, one.before[spot] } or nil
    end

    if not TP.AtBank() or GetTime() > one.till then
      table.remove(relays, index)
    elseif there then
      local bag, slot = match(there[1], "^(%d+):(%d+)$")

      table.remove(relays, index)

      -- it has gone onto a stack of yours that lay there before. Then nobody knows any more which part should go on.
      if there[3] then
        TP.Tell(format("%s lies with yours in your bags now. Click it to send it on.", one.name), true)
      else
        TP.PutStack(tonumber(bag), tonumber(slot), one.to)
      end
    end
  end

  if relays[1] then
    TP.After(LOOKS, Relay)
  end

  TP.Changed()
end

-- From wherever a stack lies to one of the four places. Returns false and why not.
function TP.CarryStack(stack, to)
  if stack.place == to then
    return true
  elseif stack.old or not TP.AtBank() then
    return false, "Open your bank first."
  elseif to == "bags" then
    return TP.TakeStack(stack)
  elseif stack.place == "bags" then
    return TP.PutStack(stack.bag, stack.slot, to)
  elseif to == "warband" and TP.realm.warband.open == false then
    return false, "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank."
  end

  local used, all = 0, 0

  for bag = 0, 4 do
    local a, b = Room(bag)

    used, all = used + a, all + b
  end

  if used >= all then
    return false, "On its way it goes through your bags, and they're full."
  end

  local before = Spots(stack.key)
  local ok, why = TP.TakeStack(stack)

  if ok then
    relays[#relays + 1] = { key = stack.key, name = TP.Thing(stack.key) or "It", count = stack.count, to = to, till = GetTime() + PATIENCE, before = before }

    if #relays == 1 then
      TP.After(LOOKS, Relay)
    end
  end

  return ok, why
end

-- What lies in the banks when none is open, from the last time that this character was at one: { place, key, id, count, old = true }
function TP.LastSeen()
  local list = {}

  for _, one in ipairs(TP.BAGPLACES) do
    for _, thing in ipairs(one[1] ~= "bags" and TP.Stored(one[1], one[1] ~= "warband" and TP.name or nil) or {}) do
      list[#list + 1] = { place = one[1], bag = 0, slot = #list, key = thing.key, id = TP.Id(thing.key), count = thing.count, old = true }
    end
  end

  return list
end

-- Bags

local sizes = {}                        -- number of an item -> how many places it has as a bag, or false
local BAGS = { INVTYPE_BAG = true, INVTYPE_QUIVER = true }

local function IsBag(link)
  return BAGS[select(9, GetItemInfo(link)) or ""] or false
end

-- how many places a bag has that isn't on. The game only tells it in the tooltip: "20 Slot Bag".
function TP.BagSize(link)
  local id = TP.Id(TP.Key(link))

  if sizes[id] == nil and GetItemInfo(link) then
    -- in some languages the words come first, and there can be signs in it that mean something else for a search
    local words = string.gsub(CONTAINER_SLOTS or "%d Slot %s", "[%(%)%.%-%+%[%]%?%*%^]", "%%%0")

    words = "^" .. string.gsub(string.gsub(words, "%%%d?%$?d", "(%%d+)"), "%%%d?%$?s", ".+")

    sizes[id] = false

    for _, line in ipairs(IsBag(link) and TP.ReadTip(TP.Link(TP.Key(link))) or {}) do
      sizes[id] = sizes[id] or tonumber(match(line, words)) or false
    end
  end

  return sizes[id] or nil
end

-- The bags that you have on, and with a bank open also those in the bank: { bag, inv = its place on you, link or nil, icon, size, used, family, bank = true }
function TP.BagSlots()
  local list = {}

  local function Add(bag, bank)
    local inv = ContainerIDToInventoryID(bag)
    local link, used, size = GetInventoryItemLink("player", inv), Room(bag)

    list[#list + 1] = { bag = bag, inv = inv, link = link, icon = GetInventoryItemTexture("player", inv), size = link and size or 0, used = used, family = link and GetItemFamily(link) or 0, bank = bank }
  end

  for _, bag in ipairs(OWN) do
    Add(bag)
  end

  if TP.AtBank() then
    for index = 1, GetNumBankSlots() or 0 do
      Add(BANKS[index], true)
    end
  end

  return list
end

-- Bags that lie around and that somebody could put on, the biggest first: { stack, link, size, family }
function TP.SpareBags(stacks)
  local list = {}

  for _, stack in ipairs(stacks) do
    local link = stack.link or stack.key and TP.Link(stack.key)
    local size = not stack.old and link and TP.BagSize(link)

    if size then
      list[#list + 1] = { stack = stack, link = link, size = size, family = GetItemFamily(link) or 0 }
    end
  end

  table.sort(list, function(a, b)
    if a.size ~= b.size then
      return a.size > b.size
    end

    return a.stack.bag * 1000 + a.stack.slot < b.stack.bag * 1000 + b.stack.slot
  end)

  return list
end

-- The best change there is right now: a spare bag that's bigger than one of yours, and which one that is. Bags for one kind of thing, like herbs, only take the place of the same kind.
function TP.BetterBag(spare, slots)
  local best

  for _, new in ipairs(spare) do
    for _, old in ipairs(slots) do
      local more = not old.bank and new.size - old.size or 0

      if more > 0 and (not old.link or old.family == new.family) and (new.family == 0 or old.link) and (not best or more > best.more) then
        best = { new = new, old = old, more = more }
      end
    end
  end

  return best
end

local job                               -- the bag that's being put on: { link, size, inv, bag, step, tries, at, till, moved, asks = the game has asked whether it may bind to you, done }

function TP.WearingBag()
  return job ~= nil
end

local function Done(ok, text)
  local one = job

  job = nil

  if CursorHasItem() then
    ClearCursor()
  end

  TP.Tell(text, not ok)
  TP.Turn()

  if one and one.done then
    TP.Safe(one.done, ok)
  end
end

-- where the new bag lies right now: in your bags, or in the game's bank while that's open
local function Find(link, not_)
  local list = { 0, 1, 2, 3, 4 }

  if TP.AtBank() then
    list[#list + 1] = -1

    for index = 1, GetNumBankSlots() or 0 do
      list[#list + 1] = BANKS[index]
    end
  end

  local id = TP.Id(TP.Key(link))

  for _, bag in ipairs(list) do
    for slot = 1, bag ~= not_ and GetContainerNumSlots(bag) or 0 do
      local here = GetContainerItemLink(bag, slot)

      if here and TP.Id(TP.Key(here)) == id and not select(3, GetContainerItemInfo(bag, slot)) then
        return bag, slot
      end
    end
  end
end

-- a free place outside of the bag that comes off. what: a link, for bags that only take one kind of thing
local function Place(what, not_)
  local list = { 0, 1, 2, 3, 4 }

  if TP.AtBank() then
    list[#list + 1] = -1

    for index = 1, GetNumBankSlots() or 0 do
      list[#list + 1] = BANKS[index]
    end
  end

  for _, bag in ipairs(list) do
    local free, family = 0, 0

    if bag ~= not_ and (GetContainerNumSlots(bag) or 0) > 0 then
      free, family = GetContainerNumFreeSlots(bag)
    end

    if (free or 0) > 0 and (not family or family == 0 or bit.band(family, GetItemFamily(what) or 0) ~= 0 and not IsBag(what)) then
      for slot = 1, GetContainerNumSlots(bag) do
        if not GetContainerItemLink(bag, slot) then
          return bag, slot
        end
      end
    end
  end
end

local Next

local function On()
  local link = GetInventoryItemLink("player", job.inv)

  return link and TP.Id(TP.Key(link)) == TP.Id(TP.Key(job.link)) and (GetContainerNumSlots(job.bag) or 0) == job.size
end

-- The game changes two bags with everything that's in them, as long as the new one is empty and big enough. When it doesn't, the old one gets emptied first, one thing after the other.
Next = function()
  if not job then
    return
  elseif InCombatLockdown() and UnitAffectingCombat("player") then
    return Done(false, "Not while you fight. Try it again after that.")
  elseif On() then
    return Done(true, job.moved > 0 and format("%s is on. What was in the old one lies in your other bags%s now.", job.link, TP.AtBank() and " and your bank" or "") or format("%s is on, with everything that was in the old one.", job.link))
  elseif GetTime() > job.till then
    return Done(false, "The game doesn't take this bag. Try it by hand.")
  end

  if job.step == "wear" then
    local bag, slot = Find(job.link, job.bag)

    if not bag then
      -- it lies in the bag that has to come off, so it goes somewhere else first
      bag, slot = Find(job.link)

      local to, place = Place(job.link, job.bag)

      if not bag then
        return Done(false, "The new bag isn't there any more.")
      elseif not to then
        return Done(false, "There's no free place outside of the old bag. Make some room first.")
      end

      ClearCursor()
      PickupContainerItem(bag, slot)
      PickupContainerItem(to, place)
      job.till = GetTime() + PATIENCE
      return TP.After(0.5, Next)
    end

    -- there are two ways to do that by hand, and the second one is for when the first one hasn't done anything
    job.tries = job.tries + 1
    ClearCursor()
    PickupContainerItem(bag, slot)

    if job.tries % 2 == 1 then
      PutItemInBag(job.inv)
    else
      PickupInventoryItem(job.inv)
    end

    job.step, job.at, job.till = "look", GetTime(), GetTime() + PATIENCE
    return TP.After(LOOKS, Next)
  elseif job.step == "look" then
    -- a bag that binds when it's put on: the game's own question is on the screen, and that one is yours to answer
    if job.asks and (StaticPopup_Visible("EQUIP_BIND") or StaticPopup_Visible("AUTOEQUIP_BIND")) then
      job.at, job.till = GetTime(), GetTime() + PATIENCE
    end

    if GetTime() - job.at < ANSWER then
      return TP.After(LOOKS, Next)
    end

    ClearCursor()

    if job.asks then
      return Done(false, "The bag isn't on, everything is where it was.")
    end

    if job.tries % 2 == 1 then
      job.step = "wear"
      return Next()
    elseif job.tries > 2 or (Room(job.bag)) == 0 then
      return Done(false, "The game doesn't take this bag. Try it by hand.")
    end

    -- the old one has to be empty
    job.step = "empty"
  end

  for slot = 1, GetContainerNumSlots(job.bag) or 0 do
    local link = GetContainerItemLink(job.bag, slot)

    if link then
      local to, place = Place(link, job.bag)

      if select(3, GetContainerItemInfo(job.bag, slot)) then
        return TP.After(LOOKS, Next)
      elseif not to then
        return Done(false, format("%d of the things in the old bag have no room anywhere else. Make some room first.", (Room(job.bag))))
      end

      ClearCursor()
      PickupContainerItem(job.bag, slot)
      PickupContainerItem(to, place)
      job.moved, job.till = job.moved + 1, GetTime() + PATIENCE
      return TP.After(BREATH, Next)
    end
  end

  -- empty: once more, and this time the game has no reason to say no
  job.step = "wear"
  TP.After(BREATH, Next)
end

for _, event in ipairs({ "EQUIP_BIND_CONFIRM", "AUTOEQUIP_BIND_CONFIRM" }) do
  TP.On(event, function()
    if job then
      job.asks = true
    end
  end)
end

-- Puts a bag on, also when the old one isn't empty. spare: one of TP.SpareBags(). slot: one of TP.BagSlots(). Returns false and why not.
function TP.WearBag(spare, slot, done)
  if job then
    return false, "One moment, a bag is being put on."
  elseif UnitAffectingCombat("player") then
    return false, "Not while you fight."
  elseif slot.link and TP.Id(TP.Key(slot.link)) == TP.Id(TP.Key(spare.link)) then
    return false, "The one that you have on is the same kind."
  elseif spare.family ~= 0 and slot.link and slot.family ~= spare.family and slot.used > 0 then
    return false, "That one only takes one kind of thing, so what's in the old bag doesn't fit. Empty it first."
  end

  job = { link = spare.link, size = spare.size, inv = slot.inv, bag = slot.bag, step = "wear", tries = 0, till = GetTime() + PATIENCE, moved = 0, done = done }

  -- out of the Extended bank or the Piggy Bank it has to come into your bags first
  if spare.stack.place == "extended" or spare.stack.place == "warband" then
    local ok, why = TP.TakeStack(spare.stack)

    if not ok then
      job = nil
      return false, why
    end

    TP.Wait(PATIENCE, function() return Find(spare.link) ~= nil or nil end, function(there)
      if there and job then
        job.till = GetTime() + PATIENCE
        Next()
      elseif job then
        Done(false, "The new bag hasn't come out of the bank.")
      end
    end)
  else
    Next()
  end

  return true
end

-- Stepping aside

-- The auction house, a vendor, the mailbox and a trade want to see your bags, and with a bank open a right-click on a thing there would put it into the bank. So the bank closes before that. What the panel
-- does at a bank for a moment on its own, with the auction house open all the time, isn't meant.
for _, event in ipairs({ "AUCTION_HOUSE_SHOW", "MAIL_SHOW", "MERCHANT_SHOW", "TRADE_SHOW", "GUILDBANKFRAME_OPENED" }) do
  TP.On(event, function()
    if TP.opt.onebag and TP.AtBank() and not TP.Visiting() then
      CloseBankFrame()
    end
  end)
end

-- The key for your bags

local key                               -- the button that the key presses
local bound = ""                        -- which keys it has. Setting them tells everybody that the keys have changed, so it only happens when something is different.

-- One bag in the place of the game's bags, for the key that opens those. In a fight it's the game's bags, because there nobody but the game may use things for you.
function TP.BagKey()
  if InCombatLockdown() then
    return
  elseif not key and not TP.opt.bagkey then
    return
  elseif not key then
    key = CreateFrame("Button", "MoophistosTradesmanBagKey", UIParent)
    key:SetScript("OnClick", function()
      if UnitAffectingCombat("player") then
        OpenAllBags()
      else
        TP.ToggleBag()
      end
    end)
  end

  local keys = {}

  for _, what in ipairs(TP.opt.bagkey and { "TOGGLEBACKPACK", "OPENALLBAGS" } or {}) do
    for _, one in ipairs({ GetBindingKey(what) }) do
      keys[#keys + 1] = one
    end
  end

  if table.concat(keys, " ") == bound then
    return
  end

  bound = table.concat(keys, " ")
  ClearOverrideBindings(key)

  for _, one in ipairs(keys) do
    SetOverrideBindingClick(key, false, one, "MoophistosTradesmanBagKey")
  end
end

TP.OnStart(TP.BagKey)
TP.On("UPDATE_BINDINGS", function() TP.BagKey() end)
