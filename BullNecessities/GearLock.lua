-- The gear lock (Moophisto's wish, December 31): what you wear stays on, and nothing goes on or comes off without a yes. On the Fresh server gear stays on when a life ends, so at level 1 one wrong click would take off a
-- piece that you can't put on again before level 80. So it has to ask before anything moves.
--
-- The game's own click on something in a bag can't be changed: whatever an addon puts in its place would make potions and trinkets stop working. So a clear cover lies on a piece of gear as soon as the mouse is on it, and
-- only takes the right-click. Everything else goes on to the button below it. The same goes for the character window while you've something in your hand. What a macro or another addon does can't be stopped beforehand. That
-- gets put back, as far as you may wear the old piece.

local _, BN = ...
local CreateFrame = MooSize.Frame

local gsub, match = string.gsub, string.match

local LAST = 19                         -- places for gear. The first one with a number is the head, 0 is only for arrows.
local SOON = 0.4                        -- seconds after the last change until it looks, so that a whole set is one question
local PATIENCE, TRIES = 0.35, 8         -- seconds between two looks whether a piece is where it should be, and how many of them
local MINE, ECHO = 4, 0.8               -- seconds in which a change after your yes is what you wanted, and how much later the server may still have a word about it
local TWIN = { [11] = 12, [12] = 11, [13] = 14, [14] = 13, [16] = 17, [17] = 16 }
local PLACES = { INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
  INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 }, INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 }, INVTYPE_TABARD = { 19 } }
-- with one of these open a right-click on something in a bag doesn't put it on: it sells it, or puts it into the bank, a letter or a trade
local WINDOWS = { "MerchantFrame", "BankFrame", "MailFrame", "TradeFrame", "AuctionFrame", "GuildBankFrame", "ItemSocketingFrame", "ExtBankFrame", "VoidStorageFrame", "EbonholdExtractionFrame", "ProjectEbonholdGuildBankPages",
  "ProjectEbonholdDragonGuildBankPages" }
local SLOTS = { "Head", "Neck", "Shoulder", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrist", "Hands", "Finger0", "Finger1", "Trinket0", "Trinket1", "Back", "MainHand", "SecondaryHand", "Ranged", "Tabard" }

local Lock = {}

BN.GearLock = Lock

local worn = {}                         -- what you wear, as far as the lock has said yes to it: place -> link
local yesTil = -99                      -- until when a change is one that you've said yes to
local dueAt                             -- when it looks what has changed
local job                               -- pieces on their way: { steps, at = the one that it's at, tries, done }
local picked                            -- where the thing in your hand comes from: { bag, slot }
local cover, net, lock                  -- the frames: on a piece in a bag, on the character window, and the padlock
local fought                            -- has something changed during a fight?

function Lock.On()
  return BN.ready and BN.me.gearlock and true or false
end

local function Number(link)
  return link and match(link, "item:(%d+)") or nil
end

local function Snapshot()
  worn = {}

  for slot = 1, LAST do
    worn[slot] = GetInventoryItemLink("player", slot)
  end
end

function Lock.Set(on)
  BN.me.gearlock = on and true or nil
  Snapshot()
  PlaySound(on and "igCharacterInfoTab" or "igMainMenuOptionCheckBoxOff")
  BN.Say(on and "Your gear is locked: nothing goes on or comes off without your yes. The padlock on your character window opens it again, or /bull lock." or "Your gear isn't locked any more.")
  BN.Changed()
end

-- the places that a thing can go to, or nil when one doesn't wear it
local function Places(link)
  local kind = link and select(9, GetItemInfo(link))
  local places = PLACES[kind or ""]

  -- a one-handed weapon only goes into the left hand of somebody who can do that
  if kind == "INVTYPE_WEAPON" then
    local both = GetSpellInfo(674)

    if not (both and GetSpellInfo(both)) and not PLACES[select(9, GetItemInfo(GetInventoryItemLink("player", 17) or 0)) or ""] then
      return { 16 }
    end
  end

  return places
end

-- is it on, and is that something to wear?
function Lock.Holds(link)
  return Lock.On() and Places(link) ~= nil
end

-- Where a thing is in your bags. The very same one, with its enchants and its affix.
local function Find(link)
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      if GetContainerItemLink(bag, slot) == link then
        return bag, slot
      end
    end
  end
end

local function Free()
  for bag = 0, 4 do
    local empty, kind = GetContainerNumFreeSlots(bag)

    if (empty or 0) > 0 and (kind or 0) == 0 then
      for slot = 1, GetContainerNumSlots(bag) or 0 do
        if not GetContainerItemLink(bag, slot) then
          return bag, slot
        end
      end
    end
  end
end

-- Moving: one piece after the other, and the next one when the server has moved the first. steps: { { link or nil for taking it off, place }, ... }. done(all of them are where they should be)

local Next

local function Finish()
  local steps, all = job.steps, true

  for _, step in ipairs(steps) do
    all = all and GetInventoryItemLink("player", step[2]) == step[1]
  end

  local done = job.done

  job, dueAt, yesTil = nil, nil, GetTime() + ECHO
  Snapshot()
  BN.Gear.Forget()
  BN.Changed()

  if done then
    done(all)
  end
end

function Next()
  local step = job and job.steps[job.at]

  if not job then
    return
  elseif not step then
    return Finish()
  elseif GetInventoryItemLink("player", step[2]) == step[1] or job.tries >= TRIES then
    job.at, job.tries, job.asked = job.at + 1, 0, nil
    return Next()
  elseif StaticPopup_Visible("EQUIP_BIND") or StaticPopup_Visible("AUTOEQUIP_BIND") then
    -- the game asks whether it may bind to you, and that's yours to answer. After a No it doesn't try again.
    job.asked, yesTil = true, GetTime() + MINE
    return BN.After(PATIENCE, Next)
  end

  -- every third look it tries once more
  if job.tries % 3 == 0 and not job.asked and not CursorHasItem() then
    yesTil = GetTime() + MINE

    if step[1] then
      local bag, slot = Find(step[1])

      if bag then
        job.own = true
        PickupContainerItem(bag, slot)
        PickupInventoryItem(step[2])
        job.own = nil
      end
    else
      local bag, slot = Free()

      if bag then
        job.own = true
        PickupInventoryItem(step[2])
        PickupContainerItem(bag, slot)
        job.own = nil
      end
    end
  end

  job.tries = job.tries + 1
  BN.After(PATIENCE, Next)
end

local function Move(steps, done)
  if job then
    return
  end

  yesTil = GetTime() + MINE
  job = { steps = steps, at = 1, tries = 0, done = done }
  Next()
end

-- for what moves gear after a click of yours, like the fishing pole. steps and done: see above
Lock.Move = Move

-- The question

local function Named(link)
  return link and (match(link, "(|c%x+)") or "|cffffffff") .. (match(link, "|h%[(.-)%]|h") or "?") .. "|r" or BN.Tongue("nothing")
end

-- "For your build it's 12% worse", and whether the old one could go on again
local function Judge(new, old)
  local build, words = BN.Build(), {}
  local more = new and build and build.class == BN.class and BN.Gear.Compare(new, build)

  if more then
    words[1] = more > 2 and BN.UI.GREEN .. BN.Speak("For your build it's %d%% better.", more) .. "|r" or more < -2 and BN.UI.EMBER .. BN.Speak("For your build it's %d%% worse.", -more) .. "|r" or BN.Tongue("For your build it's about the same.")
  end

  local needs = old and select(5, GetItemInfo(old)) or 0

  if needs > UnitLevel("player") then
    -- the name has a color of its own, and behind it goes on what was before
    words[#words + 1] = BN.UI.EMBER .. gsub(BN.Speak("You couldn't put %s on again before level %d.", Named(old), needs), "|r", "|r" .. BN.UI.EMBER) .. "|r"
  end

  return words[1] and "\n\n" .. table.concat(words, "\n") or ""
end

local TITLE = "Your gear is locked"

-- Something from a bag wants to go on. place: only there, or nil when it can choose.
function Lock.Try(bag, slot, place)
  local link = GetContainerItemLink(bag, slot)
  local places = Places(link)

  if not places or job then
    return
  end

  local armor = place or places[1]

  if InCombatLockdown() and armor < 16 then
    BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
    UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT or BN.Tongue("Not in a fight."), 1, 0.3, 0.2)
    return
  end

  local function Wear(to)
    if GetContainerItemLink(bag, slot) == link then
      Move({ { link, to } })
    end
  end

  -- an empty place comes first, and with two that are taken you say which one
  if not place and places[2] then
    local one, two = GetInventoryItemLink("player", places[1]), GetInventoryItemLink("player", places[2])

    if one and two then
      return BN.UI.Ask({ false, TITLE }, BN.Speak("Put on %s?", Named(link)) .. "\n\n1. " .. BN.Speak("instead of %s", Named(one)) .. "\n2. " .. BN.Speak("instead of %s", Named(two)) .. Judge(link, one), "The first one", function()
        Wear(places[1])
      end, "Leave it", false, nil, nil, { "The second one", function() Wear(places[2]) end })
    end

    armor = one and places[2] or places[1]
  end

  local old = GetInventoryItemLink("player", armor)

  BN.UI.Ask({ false, TITLE }, (old and BN.Speak("Put on %s instead of %s?", Named(link), Named(old)) or BN.Speak("Put on %s?", Named(link))) .. Judge(link, old), "Put it on", function() Wear(armor) end, "Leave it", false, nil, nil,
    { "Open the lock", function()
      Lock.Set(false)
      Wear(armor)
    end })
end

function Lock.TryOff(slot)
  local link = GetInventoryItemLink("player", slot)

  if not link or job then
    return
  end

  BN.UI.Ask({ false, TITLE }, BN.Speak("Take off %s?", Named(link)) .. Judge(nil, link), "Take it off", function()
    if not Free() then
      return BN.Say("Your bags are full.")
    end

    Move({ { nil, slot } })
  end, "Leave it", false, nil, nil, { "Open the lock", function() Lock.Set(false) end })
end

-- The cover on a piece in a bag

local function Busy()
  if SpellIsTargeting() or CursorHasItem() then
    return true
  end

  for _, name in ipairs(WINDOWS) do
    local frame = _G[name]

    if type(frame) == "table" and frame.IsVisible and frame:IsVisible() then
      return true
    end
  end

  return false
end

local function Does(button, what, ...)
  local run = button:GetScript(what)

  if run then
    run(button, ...)
  end
end

local function Build()
  cover = CreateFrame("Button", "BullNecessitiesGearCover", UIParent)
  cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cover:RegisterForDrag("LeftButton")
  cover:Hide()
  cover:SetScript("OnEnter", function(self) Does(self.over, "OnEnter") end)
  cover:SetScript("OnLeave", function(self)
    Does(self.over, "OnLeave")
    self:Hide()
  end)
  cover:SetScript("OnClick", function(self, which)
    if which == "RightButton" and not IsModifiedClick() then
      GameTooltip:Hide()
      Lock.Try(self.bag, self.slot)
    else
      self.over:Click(which)
    end
  end)
  cover:SetScript("OnDragStart", function(self)
    Does(self.over, "OnDragStart", "LeftButton")
    self:Hide()
  end)
  cover:SetScript("OnReceiveDrag", function(self) Does(self.over, "OnReceiveDrag") end)
  cover:SetScript("OnUpdate", function(self)
    if not Lock.On() or not self.over:IsVisible() or Busy() or GetContainerItemLink(self.bag, self.slot) ~= self.link then
      self:Hide()
    end
  end)
end

-- The mouse is on something in a bag. The buttons of the game's own bags, and of all addons that use the same ones, say with their number which place they are.
local function OnBag(tip, bag, slot)
  local button = Lock.On() and tip:GetOwner()
  local parent = button and button.GetParent and button:GetParent()

  if not parent or button == cover or button:GetObjectType() ~= "Button" or button:GetID() ~= slot or parent:GetID() ~= bag or Busy() then
    return
  end

  local link = GetContainerItemLink(bag, slot)

  if not Places(link) then
    return
  elseif not cover then
    Build()
  end

  cover.over, cover.bag, cover.slot, cover.link = button, bag, slot, link
  cover:SetParent(button)
  cover:SetFrameLevel(button:GetFrameLevel() + 6)
  cover:ClearAllPoints()
  cover:SetAllPoints(button)
  cover:Show()
end

-- The character window: while there's a piece of gear in your hand a clear net lies on it, and says where you drop it.

local function Under()
  for slot, name in ipairs(SLOTS) do
    local frame = _G["Character" .. name .. "Slot"]

    if frame and frame:IsVisible() and MouseIsOver(frame) then
      return slot
    end
  end
end

local function Drop()
  local from, slot = picked, Under()

  ClearCursor()

  if not from then
    return
  end

  local places, fits = Places(GetContainerItemLink(from[1], from[2])), nil

  for _, place in ipairs(places or {}) do
    fits = fits or place == slot and place or nil
  end

  if not slot or fits then
    BN.After(0.1, function() Lock.Try(from[1], from[2], fits) end)
  end
end

local function Window()
  if lock or not _G.PaperDollFrame then
    return
  end

  local on = _G.CharacterModelFrame or _G.PaperDollFrame

  lock = CreateFrame("Button", "BullNecessitiesPadlock", _G.PaperDollFrame)
  lock:SetFrameLevel(on:GetFrameLevel() + 8)
  lock:SetWidth(22)
  lock:SetHeight(22)
  lock:SetPoint("BOTTOMLEFT", on, "BOTTOMLEFT", 4, 4)
  BN.UI.Fill(lock, 0.05, 0.04, 0.07, 0.72)
  lock.edge = BN.UI.Edge(lock, 0.7)
  lock.art = BN.UI.Art(lock, "Lock", 2, -2, 18, 18, "OVERLAY")
  lock:SetScript("OnClick", function() Lock.Set(not Lock.On()) end)
  BN.UI.Tip(lock, function() return Lock.On() and "Your gear is locked" or "Lock your gear" end, function()
    return Lock.On() and "Nothing goes on or comes off without your yes. Click: open the lock." or "Then nothing goes on or comes off any more without your yes: no wrong click in a bag, and nothing that another addon does. Click: lock it."
  end)

  net = CreateFrame("Button", "BullNecessitiesGearNet", _G.PaperDollFrame)
  net:SetAllPoints(_G.PaperDollFrame)
  net:SetFrameLevel(on:GetFrameLevel() + 20)
  net:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  net:Hide()
  net:SetScript("OnReceiveDrag", Drop)
  net:SetScript("OnClick", function(_, which)
    if which == "RightButton" then
      ClearCursor()
    else
      Drop()
    end
  end)

  -- it only looks while the character window is open
  lock:SetScript("OnUpdate", function()
    local kind, _, link = GetCursorInfo()

    BN.UI.Show(net, Lock.On() and kind == "item" and Places(link) ~= nil)
  end)
end

local function Paint()
  Window()

  if lock then
    local on = Lock.On()

    lock.art:SetVertexColor(on and 1 or 0.62, on and 0.8 or 0.58, on and 0.3 or 0.6)
    lock.art:SetAlpha(on and 1 or 0.65)
  end
end

-- What has changed without a yes

local function Changes()
  local list = {}

  for slot = 1, LAST do
    local now, was, twin = GetInventoryItemLink("player", slot), worn[slot], TWIN[slot]

    if now == was or twin and now == worn[twin] and GetInventoryItemLink("player", twin) == was then
      -- the same, or the two have only changed places
    elseif now and was and Number(now) == Number(was) and not Find(was) then
      -- the same piece with another enchant, gem or affix
    else
      list[#list + 1] = { slot = slot, now = now, was = was }
    end
  end

  return list
end

local function Look()
  dueAt = nil

  if not Lock.On() or job then
    return Snapshot()
  end

  local list = Changes()

  if GetTime() < yesTil or not list[1] then
    return Snapshot()
  elseif InCombatLockdown() then
    fought = true
    return
  end

  local back, lost = {}, nil

  for _, one in ipairs(list) do
    if one.was and ((select(5, GetItemInfo(one.was)) or 0) > UnitLevel("player") or not Find(one.was)) then
      lost = lost or one
    else
      back[#back + 1] = { one.was, one.slot }
    end
  end

  fought = nil

  -- the old piece can't go on again, or it's gone: then it only says so
  if lost then
    local needs = select(5, GetItemInfo(lost.was)) or 0

    BN.Say("Your gear is locked, but a macro or another addon was quicker: %s is off%s.", Named(lost.was), needs > UnitLevel("player") and BN.Speak(", and you can only put it on again at level %d", needs) or "")
  end

  if not back[1] then
    return Snapshot()
  end

  local forth, words = {}, {}

  for _, one in ipairs(list) do
    if one ~= lost then
      forth[#forth + 1] = { one.now, one.slot }

      if #words < 6 then
        words[#words + 1] = one.now and one.was and BN.Speak("%s instead of %s", Named(one.now), Named(one.was)) or one.now and BN.Speak("%s, that place was empty", Named(one.now)) or BN.Speak("%s comes off", Named(one.was))
      end
    end
  end

  Move(back, function(all)
    if all then
      BN.UI.Ask({ false, TITLE }, BN.Tongue("A macro, a set or another addon wanted this, and I've put it back:") .. "\n\n" .. table.concat(words, "\n") .. (#forth > #words and "\n" .. BN.Speak("and %d more", #forth - #words) or "") .. "\n\n"
        .. BN.Tongue("Should it be like that?"), "Yes, change it", function() Move(forth) end, "Leave it", false, nil, nil, { "Open the lock", function()
          Lock.Set(false)
          Move(forth)
        end })
    end
  end)
end

local function Soon()
  if Lock.On() and not job then
    dueAt = GetTime() + SOON
  end
end

BN.On("PLAYER_EQUIPMENT_CHANGED", Soon)
BN.On("PLAYER_REGEN_ENABLED", function()
  if fought then
    Soon()
  end
end)

BN.Start(function()
  Snapshot()
  BN.View(Paint)
  BN.Every(0.1, function()
    if dueAt and GetTime() >= dueAt then
      Look()
    end
  end)

  hooksecurefunc(GameTooltip, "SetBagItem", function(...) BN.Safe(OnBag, ...) end)
  hooksecurefunc("PickupContainerItem", function(bag, slot) picked = { bag, slot } end)
  -- A piece that you wear and take into your hand is still on until you drop it somewhere. So it goes back right away, and then comes the question.
  hooksecurefunc("PickupInventoryItem", function(slot)
    if not Lock.On() or job or not CursorHasItem() or slot < 1 or slot > LAST then
      return
    end

    local _, id = GetCursorInfo()

    if tostring(id) == Number(GetInventoryItemLink("player", slot)) then
      ClearCursor()
      BN.After(0.1, function() Lock.TryOff(slot) end)
    end
  end)

  -- the game's small list of what else fits a place puts it on with one click
  local flyout = _G.PaperDollFrameItemFlyout

  if flyout and flyout.HookScript then
    flyout:HookScript("OnShow", function(self)
      if Lock.On() then
        self:Hide()
      end
    end)
  end
end)
