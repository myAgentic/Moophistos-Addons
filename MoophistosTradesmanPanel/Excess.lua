-- Clear out: a small window that offers to get rid of two kinds of things (Moophisto's wish, January 2, 2027). What has just been looted or has come back from an expired auction and no vendor pays
-- for, and what there's far too much of, counted over your bags, your bank, the Extended bank and Moo's Piggy Bank. It only ever offers: nothing is sold or deleted without a click on that very line, each thing is
-- offered once per login, and "Keep" means never again. What a vendor pays for is sold and never deleted.

local _, TP = ...

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local concat, sort = table.concat, table.sort
local find, format, gsub = string.find, string.format, string.gsub

local SETTLED = 1.5                     -- seconds until the rest of the loot, or of the mail, is there, too
local LATER = 2                         -- so often it looks again whether nothing is in the way any more
local OVER = 1.2                        -- what comes out of a window that has just been closed is on its way for so long
local STEP = 0.2                        -- seconds from one stack to the next one
local OWN = 56807                       -- the numbers of the game's own items end before this one, everything above is Ebonhold's
local EPIC = 4                          -- what's that good is never rubbish just because no vendor wants it
local SHARD = 6265                      -- a warlock makes Soul Shards on purpose
local CALM = 0.7                        -- when the lines have moved, a click counts again after so long, or the second one of a double click would hit another thing
local ROWS, HIGH, WIDE = 7, 24, 678

local Excess = {}

TP.Excess = Excess

local popup
local Arrived
local shape, movedAt = "", -99          -- which lines the window shows, and when they've moved the last time
local came = {}                         -- key of a thing that no vendor pays for -> { count = how many have come, back = from an expired auction }
local had                               -- key -> how many were in the bags the last time. nil: nobody has looked yet
local made = {}                         -- keys of what this character has made itself: that's wanted
local offered = {}                      -- what has been offered since the login
local open, shutAt = {}, -99            -- the windows that are open, and when the last one was closed
local backAt = -99                      -- when the last thing has come out of the mail for an expired auction
local pending, waits = false, false     -- is there something to look at, and does it wait already?
local everything = false                -- the window was opened by hand, so it shows all there is
local paused = false                    -- a fight has closed it
local busy = false

for _, pair in ipairs({ { "MAIL_SHOW", "MAIL_CLOSED" }, { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" }, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" }, { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
  { "TRADE_SHOW", "TRADE_CLOSED" }, { "MERCHANT_SHOW", "MERCHANT_CLOSED" } }) do
  TP.On(pair[1], function()
    -- what has come before that is still loot
    if had and not next(open) then
      TP.Safe(Arrived)
    end

    open[pair[1]] = true
  end)
  TP.On(pair[2], function()
    if open[pair[1]] then
      open[pair[1]], shutAt = nil, GetTime()
      Excess.Soon(OVER + 0.3)
    end
  end)
end

-- What you've said "Keep" to: "new:" or "much:" and the number of the thing, or its key when it's about the amount
local function Mark(one)
  return one.much and "much:" .. one.key or "new:" .. one.id
end

function Excess.Kept()
  local count = 0

  for _ in pairs(TP.lists.noask) do
    count = count + 1
  end

  return count
end

-- Everything in the bags by its key: { { bag, slot, link, count, locked }, ..., sum }
local function Stacks()
  local all = {}

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)

    if key then
      all[key] = all[key] or { sum = 0 }
      all[key].sum = all[key].sum + count
      all[key][#all[key] + 1] = { bag = bag, slot = slot, link = link, key = key, count = count, whole = count, locked = locked }
    end
  end)

  return all
end

-- What nobody should offer to throw away or sell, whatever it's for. one: the first stack of it
local function Barred(id, one)
  local look = TP.Look(one.bag, one.slot)

  return id == SHARD or TP.Auto(id) ~= nil or TP.ForQuest(one.bag, one.slot, one.link) or look.starts or look.conjured or look.opens or TP.NoTrash(id, one.link) ~= nil or TP.InSet(id)
end

-- The same for one that no vendor pays for. back: you wanted to sell it, so nothing of yours needs it, and it may be gear.
local function Wanted(id, key, link, back)
  local kept = TP.Kept(key)
  local _, _, quality, _, _, kind = GetItemInfo(link)

  if kept and not (back and kept == "own") or TP.Tome(id) then
    return true
  elseif back then
    return false
  end

  return quality >= EPIC or kind == "Key" or IsEquippableItem(link) and true or id >= OWN and TP.AutoBase(id) == id or TP.IsNeeded(id) == true
end

-- what it brings at the auction house after the fee, or nil
local function Worth(key, one, count)
  local price = not TP.Look(one.bag, one.slot).bound and TP.Fair(key)

  return price and TP.Net(price) * count or nil
end

-- Whole stacks, the small ones first, until so many are together: the list, and how many that are
local function Whole(stacks, most)
  local list, sum = {}, 0

  sort(stacks, function(a, b)
    if a.count ~= b.count then
      return a.count < b.count
    end

    return a.bag * 100 + a.slot < b.bag * 100 + b.slot
  end)

  for _, one in ipairs(stacks) do
    if not one.locked and sum + one.count <= most then
      list[#list + 1], sum = one, sum + one.count
    end
  end

  return list, sum
end

-- So many of them and no more, also a part of a stack
local function Exactly(stacks, most)
  local list, sum = Whole(stacks, most)

  if sum < most then
    for _, one in ipairs(stacks) do
      if not one.locked and one.count > most - sum then
        one.count = most - sum
        list[#list + 1], sum = one, most

        break
      end
    end
  end

  return list, sum
end

-- How many stacks of one thing are still fine. 0: as many as you like
function Excess.Limit()
  return TP.opt.offermuch and max(1, floor(tonumber(TP.opt.muchstacks) or 10)) or 0
end

-- The lines: { { key, id, link, name, quality, texture, count, what = "sell", "delete" or "fetch", list = the stacks that go, much = it's about the amount, back, value, worth, have, stay, banks }, ... }, and whether
-- something isn't offered because a part of your quest log is folded up. all: also what was there before, and not only what has just come.
function Excess.Find(all)
  local list, blind = {}, false
  local stacks, banks = Stacks(), TP.Banked()
  local limit = Excess.Limit()
  local needed, folded

  local function Need(id)
    if not needed then
      needed, folded = TP.Needed()
    end

    return needed[id] or 0
  end

  local function Row(key, id, one, more)
    local name, _, quality, _, _, _, _, _, _, texture = GetItemInfo(one.link)

    more.key, more.id, more.link, more.name, more.quality, more.texture = key, id, one.link, name, quality, texture or TP.Icon(key)

    if all or not TP.lists.noask[Mark(more)] then
      list[#list + 1] = more
    end
  end

  for key, mine in pairs(stacks) do
    local one, id = mine[1], TP.Id(key)
    -- without a name the server hasn't told what it is, and then nobody can say anything about it
    local name, _, _, _, _, _, _, size = GetItemInfo(one.link)
    local vendor, new = TP.Vendor(one.link), came[key]
    local sum = mine.sum + (banks[key] or 0)
    local much = name and limit > 0 and sum - limit * (size or 1) >= (size or 1)
    local nothing = name and vendor == 0 and (new or all)

    if nothing and (all or TP.opt.offernew) and not Barred(id, one) and not Wanted(id, key, one.link, new and new.back) then
      Need(id)

      if folded then
        blind = true
      else
        local goes, count = Exactly(mine, all and mine.sum or min(new.count, mine.sum))

        if count > 0 then
          Row(key, id, one, { what = "delete", list = goes, count = count, back = new and new.back, looted = new and not new.back, worth = Worth(key, one, count) })
          much = false
        end
      end
    end

    if much and not Barred(id, one) then
      local kept, how = TP.Kept(key), MooYours.Of(id)
      -- "own" is only Bull Necessities by Moophisto saving all of Ebonhold's items from the vendor. And what you've bought or taken out of your mail is there for a reason, unless nobody wanted it.
      if (not kept or kept == "own") and (all or not how or new and new.back) then
        local stay = max(limit * (size or 1), Need(id))
        local goes, count = Whole(mine, sum - stay)
        local what = vendor > 0 and "sell" or "delete"

        if count < (size or 1) and sum - stay - count >= (size or 1) and (banks[key] or 0) > 0 and tonumber(key) then
          -- most of it lies in the banks. Only the numbers of items work for that, see TP.Fetch
          goes, what, count = {}, "fetch", min(sum - stay, banks[key])
        end

        if count > 0 then
          Row(key, id, one, { what = what, list = goes, count = count, much = true, have = sum, stay = sum - count, banks = banks[key] or 0, value = vendor * count, worth = Worth(key, one, count) })
        end
      end
    end
  end

  -- what comes first is what there's most of to get, and after that by name
  sort(list, function(a, b)
    if (a.much or false) ~= (b.much or false) then
      return not a.much
    elseif (a.value or 0) ~= (b.value or 0) then
      return (a.value or 0) > (b.value or 0)
    elseif a.name ~= b.name then
      return a.name < b.name
    end

    return a.key < b.key
  end)

  return list, blind
end

-- What can be done right now? Without the Toolbelt's vendor nobody can sell anything on the road, so that's offered at the next one.
local function Can(one)
  if one.what == "sell" then
    return TP.AtVendor() or TP.Owns("vendor")
  elseif one.what == "fetch" then
    return TP.AtBank() or TP.Owns("bank")
  end

  return true
end

-- Doing it

-- they're gone, so they don't count as new any more
local function Less(key, count)
  local new = came[key]

  if new then
    new.count = new.count - count

    if new.count <= 0 then
      came[key] = nil
    end
  end
end

local function Delete(one)
  local at, gone = 0, 0

  busy = true

  local function Next()
    at = at + 1

    local stack = one.list[at]

    if stack and not CursorHasItem() and not SpellIsTargeting() and TP.DeleteStack(stack) then
      gone = gone + stack.count

      return TP.After(STEP, Next)
    end

    busy = false
    Less(one.key, gone)

    if gone > 0 then
      TP.Say("Deleted: %s x%d. Ebonhold's Item Recovery, in the menu with the question mark, has the last 100 things.", one.link, gone)
    end

    if stack then
      TP.Tell(gone > 0 and "Not all of it is gone, something was in the way." or "Put down what's on your cursor first.", true)
    end

    TP.Changed()
  end

  Next()
end

local function Sell(one)
  local visit = not TP.AtVendor()
  local ok, why

  local function Done(count, copper)
    busy = false

    if count > 0 then
      TP.Say("Sold, because you had far too much of it: %s x%d, for %s.", one.link, one.count, TP.Money(copper))
    end

    if visit and TP.AtVendor() then
      CloseMerchant()
    end

    TP.Changed()
  end

  busy = true
  ok, why = TP.SellFromHere(one.list, Done)

  if not ok then
    busy = false
    TP.Tell(why, true)
  elseif visit then
    -- when no vendor opens, nobody says so
    TP.After(15, function()
      if busy and not TP.Selling() then
        busy = false
      end
    end)
  end
end

local function Fetch(one)
  local size = select(8, GetItemInfo(one.link)) or 1
  local count = min(one.count, max(0, TP.FreeSlots() - 1) * size)

  if count == 0 then
    return TP.Tell("Your bags are full.", true)
  end

  busy = true

  local ok, why = TP.Fetch({ [one.id] = count }, function(fine, problem, got)
    busy = false
    TP.Tell(fine and format("%d of them are in your bags now. The next click gets rid of them.", got or 0) or problem, not fine)
    TP.Changed()
  end)

  if not ok then
    busy = false
    TP.Tell(why, true)
  end
end

-- the same line as it is now, because things can have moved since it was drawn
local function Again(one)
  for _, now in ipairs((Excess.Find(everything))) do
    if now.key == one.key and now.what == one.what and (now.much or false) == (one.much or false) and now.count == one.count then
      return now
    end
  end
end

-- A click on the button of a line. What's worth something asks once more.
function Excess.Do(one)
  if GetTime() - movedAt < CALM then
    return
  elseif busy or TP.Selling() or TP.Fetching() then
    return TP.Tell("One moment, I'm already at it.", true)
  elseif UnitIsDeadOrGhost("player") or UnitAffectingCombat("player") then
    return TP.Tell("Not during a fight, and not while you're dead.", true)
  elseif CursorHasItem() then
    return TP.Tell("Put down what's on your cursor first.", true)
  end

  local function Go()
    local now = Again(one)

    if not now then
      TP.Tell("That has just changed. Have a look at the line again.", true)
    elseif now.what == "fetch" then
      Fetch(now)
    elseif now.what == "sell" then
      Sell(now)
    else
      Delete(now)
    end
  end

  local dear = (one.worth or 0) >= TP.LITTLE and (one.worth or 0) > (one.value or 0)

  -- far too much of something without a price can still be Ebonhold's own, and the count of the banks is as old as the last visit
  if one.what == "delete" and (dear or one.much or one.quality >= 3) then
    UI.Ask({ false, "Delete these for good?" }, format("%s x%d.%s\n\nDeleted by mistake? Ebonhold's Item Recovery, in the menu with the question mark, has the last 100 things.", one.link, one.count,
      dear and format(" At the auction house they bring about %s.", TP.Coins(one.worth)) or ""), "Delete them", Go, "Cancel")
  elseif one.what == "sell" and dear and one.worth - one.value >= TP.LITTLE then
    UI.Ask({ false, "Sell these to a vendor?" }, format("%s x%d for %s. At the auction house they bring about %s.", one.link, one.count, TP.Money(one.value), TP.Coins(one.worth)), "Sell them", Go, "Cancel")
  else
    Go()
  end
end

-- never offer this one again
function Excess.Keep(one)
  TP.lists.noask[Mark(one)] = true

  if not one.much then
    came[one.key] = nil
  end

  TP.Changed()
end

-- The window

local function Why(one)
  if one.what == "fetch" then
    return format("you have %d, %d in your banks", one.have, one.banks)
  elseif one.much then
    return format("you have %d, %d stay", one.have, one.stay)
  end

  return one.back and "nobody bought it" or one.looted and "looted" or "in your bags"
end

local WORDS = { sell = "Sell %d", delete = "Delete %d", fetch = "Get %d out" }
local TIPS = {
  sell = "A vendor gets them, with the Toolbelt's one from anywhere. He gives the last 12 things back if you change your mind.",
  delete = "No vendor pays for them, so they're thrown away.",
  fetch = "They're in your banks. This gets them into your bags, as many as fit, and the next click gets rid of them.",
}

local function Paint(row, one)
  if not row.go then
    row.go = UI.Push(row, "", 430, -1, 92, function() Excess.Do(row.item) end)
    row.always = UI.Quiet(UI.Push(row, "Always", 526, -1, 52, function()
      local item = row.item

      TP.AskTrash({ TP.AutoBase(item.id) }, item.name, function() came[item.key] = nil end)
    end))
    row.keep = UI.Quiet(UI.Push(row, "Keep", 582, -1, 42, function() Excess.Keep(row.item) end))
    UI.Tip(row.go, "Get rid of them", function() return TIPS[row.item.what] end)
    UI.Tip(row.always, "Always delete it", "Puts it on the list of Moo Delete: from then on it's gone as soon as you've looted one. It asks you first.")
    UI.Tip(row.keep, "Keep it", "It stays, and I don't offer that again.")
  end

  row.icon:SetTexture(one.texture)
  row.text[1]:SetText(TP.Colored(one.name, one.quality) .. (one.count > 1 and " x" .. one.count or ""))
  row.text[2]:SetText(UI.GREY .. Why(one) .. "|r")
  row.text[3]:SetText(one.what == "sell" and TP.Money(one.value) or one.worth and (one.worth >= TP.LITTLE and UI.ORANGE or UI.GREY) .. "auction "  .. TP.Coins(one.worth) .. "|r" or "")
  row.go:SetText(format(WORDS[one.what], one.count))
  UI.Look(row.go, one.what == "delete" and "danger" or "quiet")
  UI.Enable(row.go, not busy and Can(one) and GetTime() - movedAt >= CALM)
  UI.Show(row.always, not one.much)
end

-- the lines that the window has: by itself only what can be done here and now
local function Lines()
  local list, blind = Excess.Find(everything)

  for index = #list, 1, -1 do
    if not everything and not Can(list[index]) then
      table.remove(list, index)
    end
  end

  return list, blind
end

local function Refresh()
  local list, blind = Lines()

  local now = {}

  for index, one in ipairs(list) do
    offered[Mark(one)], now[index] = true, Mark(one) .. one.what
  end

  now = concat(now, " ")

  if now ~= shape then
    shape, movedAt = now, GetTime()
  end

  popup.list:Set(list)
  popup.none:SetText(list[1] and "" or busy and "One moment..." or blind and "A part of your quest log is folded up, so I can't see what your quests want. Unfold it, and I look again." or "All tidy. Nothing worthless, and not too much of anything.")
  popup.new:SetChecked(TP.opt.offernew)
  popup.much:SetChecked(TP.opt.offermuch)

  local kept = Excess.Kept()

  popup.again:SetText(kept > 0 and format("Offer kept ones again (%d)", kept) or "Offer kept ones again")
  UI.Enable(popup.again, kept > 0)

  return list
end

local function Build()
  popup = UI.Popup("TradesmanPanelExcess", WIDE, 318, "Clear out?", nil, true)
  UI.Drag(popup, "excess")
  UI.Place(popup, "excess", 0, -60)
  UI.Label(popup, "GameFontHighlightSmall", 20, -38, WIDE - 40):SetText("No vendor pays for it, or you have far too much of it. Nothing goes without your click.")

  local box = UI.Box(popup, 18, -58, WIDE - 36, ROWS * HIGH + 4)

  popup.list = UI.List(box, 1, -2, WIDE - 38, ROWS, HIGH, { { 24, 162 }, { 190, 146 }, { 336, 86, "RIGHT" } }, Paint, function() end)
  popup.none = UI.Label(box, "GameFontHighlight", 40, -66, WIDE - 116, "CENTER")
  popup.new = UI.Tick(popup, 18, -236, 440, "Ask me about loot and expired auctions that no vendor pays for", function(on)
    TP.opt.offernew = on
  end)
  UI.Tip(popup.new, "Worthless things", "Once for each thing, after a fight or when your mail is through. Quest items, what you've protected or keep, what your recipes and contracts need, tomes, gear that you've looted and what's epic are never offered.")
  popup.much = UI.Tick(popup, 18, -256, 190, "Ask me when I have more than", function(on)
    TP.opt.offermuch = on
  end)
  UI.Tip(popup.much, "Far too much", "Counted over your bags, your bank, the Extended bank and Moo's Piggy Bank. So many full stacks stay with you, or as much as your quests and your queue want. Things that don't stack count one by one.")
  popup.input = UI.Input(popup, 222, -256, 40, 4, "", function(words)
    local stacks = tonumber(words)

    if stacks and stacks >= 1 then
      TP.opt.muchstacks = floor(stacks)
    end
  end)
  UI.Label(popup, "GameFontHighlightSmall", 270, -261, 240):SetText("full stacks of one thing")
  UI.Quiet(UI.Push(popup, "Not now", 18, -284, 100, function() popup:Hide() end))
  popup.again = UI.Quiet(UI.Push(popup, "", WIDE - 218, -284, 200, function()
    wipe(TP.lists.noask)
    wipe(offered)
  end))
  UI.Tip(popup.again, "Offer kept ones again", "Everything that you've said \"Keep\" to in this window.")
  popup.clock = 0
  popup:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if self.clock > 0.25 then
      self.clock = 0

      -- the last one is done, and nobody has asked for the window
      if not Refresh()[1] and not everything and not busy then
        self:Hide()
      end
    end
  end)
end

local function Show(all)
  if not popup then
    Build()
  end

  everything, movedAt = all, GetTime()
  popup.input:SetText(tostring(TP.opt.muchstacks))
  popup:Show()
  popup:Raise()
  Refresh()
end

-- by hand: everything that there is, also what you've said "Keep" to
function Excess.Open()
  Show(true)
end

-- By itself

-- Is it a bad moment? At the mailbox it only waits until everything is out.
local function Blocked()
  if UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or CursorHasItem() or SpellIsTargeting() or busy or TP.Mailing() or TP.Visiting() or TP.Fetching() or TP.Selling() or TP.Sorting() then
    return true
  elseif GetTime() - backAt < SETTLED or open.TRADE_SHOW or open.GUILDBANKFRAME_OPENED or open.AUCTION_HOUSE_SHOW and not TP.HouseAway() then
    return true
  end

  for _, frame in ipairs(UI.asking) do
    if frame:IsShown() then
      return true
    end
  end

  return false
end

-- What's new in the bags since the last time. What came out of a window was wanted, and so is what you've made yourself. Things from expired auctions come with Excess.Came.
function Arrived()
  local before, loot = had, not next(open) and GetTime() - shutAt > OVER
  local stacks = Stacks()

  had = {}

  for key, mine in pairs(stacks) do
    local more = before and mine.sum - (before[key] or 0) or 0

    had[key] = mine.sum

    if loot and more > 0 and not made[key] and not (came[key] and came[key].back) then
      came[key] = came[key] or { count = 0 }
      came[key].count = came[key].count + more
    end
  end

  -- what's out of the mail can still be on its way into the bags
  if GetTime() - backAt >= SETTLED then
    for key, new in pairs(came) do
      new.count = min(new.count, stacks[key] and stacks[key].sum or 0)
      came[key] = new.count > 0 and new or nil
    end
  end

  wipe(made)
end

local function Look()
  pending = false
  Arrived()

  if popup and popup:IsShown() then
    return
  elseif paused then
    paused = false

    if Lines()[1] then
      return Show(everything)
    end
  end

  if not (TP.opt.offernew or TP.opt.offermuch) then
    return
  end

  for _, one in ipairs((Lines())) do
    if not offered[Mark(one)] then
      return Show(false)
    end
  end
end

-- a moment later, when everything has come and nothing is in the way
function Excess.Soon(seconds)
  pending = true

  if waits or not TP.me then
    return
  end

  waits = true
  TP.After(seconds or SETTLED, function()
    waits = false

    if not pending then
      return
    elseif Blocked() then
      -- what comes out of a window mustn't count as loot later on
      if next(open) then
        TP.Safe(Arrived)
      end

      return Excess.Soon(LATER)
    end

    TP.Safe(Look)
  end)
end

-- out of the mail, from an auction that nobody wanted, see History.lua
function Excess.Came(key, count)
  local new = came[key]

  if not new or not new.back then
    new = { count = 0, back = true }
    came[key] = new
  end

  new.count, backAt = new.count + count, GetTime()
  Excess.Soon()
end

local create

TP.On("CHAT_MSG_LOOT", function(text)
  create = create or gsub(LOOT_ITEM_CREATED_SELF or "", "%%s.*$", "")

  local key = create ~= "" and type(text) == "string" and find(text, create, 1, true) == 1 and TP.Key(text)

  if key then
    made[key] = true
  end
end)
TP.On("BAG_UPDATE", function()
  if had then
    Excess.Soon()
  end
end)
TP.On("MERCHANT_SHOW", function() Excess.Soon(2.5) end)
TP.On("BANKFRAME_OPENED", function() Excess.Soon(3) end)
TP.On("PLAYER_REGEN_DISABLED", function()
  if popup and popup:IsShown() then
    paused = true
    popup:Hide()
  end
end)
TP.On("PLAYER_REGEN_ENABLED", function()
  if paused then
    Excess.Soon()
  end
end)
TP.On("PLAYER_ENTERING_WORLD", function() wipe(open) end)
TP.OnStart(function()
  -- what's there at the login isn't new
  TP.After(6, function() TP.Safe(Arrived) end)
end)
