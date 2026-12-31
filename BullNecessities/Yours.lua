-- What you take out of your mail, buy from a vendor, buy back or get in a trade is there because you want it. So no vendor gets it by itself afterwards, a player's wish. Bull Necessities by Moophisto and
-- Moophisto's Tradesman Panel share this file: it only remembers what came that way, how many of it, and forgets it when the last one is gone. Whoever sells something by itself asks here first.

local VERSION = 1

if _G.MooYours and _G.MooYours.VERSION >= VERSION then
  return
end

local match, max, min = string.match, math.max, math.min

local WAITS = 20                        -- seconds for something to arrive
local GONE = 90                         -- so long something may be away, on its way from one bag into another one or onto the body

local Yours = _G.MooYours or { stores = {}, ears = {} }

_G.MooYours = Yours
Yours.VERSION = VERSION
Yours.coming = Yours.coming or {}

local coming = Yours.coming             -- number of an item -> { how = "mail", "vendor", "back" or "trade", had = how many there were, till }

local function Id(link)
  return tonumber(match(link or "", "item:(%d+)"))
end

-- Where it's kept: a table of the addon's own, for this character. Several addons can each have one, and all of them know the same.
function Yours.Keep(store)
  for _, other in ipairs(Yours.stores) do
    for id, one in pairs(other) do
      store[id] = store[id] or { one[1], one[2], one[3] }
    end

    for id, one in pairs(store) do
      other[id] = other[id] or { one[1], one[2], one[3] }
    end

    if other == store then
      return
    end
  end

  Yours.stores[#Yours.stores + 1] = store
end

local function Put(id, count, how)
  for _, store in ipairs(Yours.stores) do
    store[id] = count and { count, how, time() } or nil
  end
end

-- How did it come: "mail", "vendor", "back" or "trade", and how many of it are still there. nil for everything else.
function Yours.Of(id)
  local one = Yours.stores[1] and Yours.stores[1][id]
  local count = one and min(one[1], GetItemCount(id) or 0) or 0

  if count > 0 then
    return one[2], count
  end
end

-- run() whenever something has arrived
function Yours.Listen(run)
  Yours.ears[#Yours.ears + 1] = run
end

-- it may go like everything else
function Yours.LetGo(id)
  coming[id] = nil
  Put(id)
end

-- An item is on its way to you. mail: the number of the letter that it's in. An addon can say which letters aren't meant (Yours.Not), like auctions that nobody wanted and that go to a vendor right away.
function Yours.Expect(link, how, mail)
  local id = Id(link)

  if id and not (mail and Yours.Not and Yours.Not(mail)) then
    coming[id] = { how = how, had = coming[id] and coming[id].had or GetItemCount(id) or 0, till = GetTime() + WAITS }
  end
end

-- looks what has arrived, and what's gone
local function Look()
  local now, news = GetTime(), false

  for id, one in pairs(coming) do
    local have = GetItemCount(id) or 0

    if have > one.had then
      local store = Yours.stores[1]
      local old = store and store[id] and min(store[id][1], one.had) or 0

      Put(id, old + have - one.had, one.how)
      one.had, news = have, true
    elseif have < one.had then
      one.had = have
    end

    if now > one.till then
      coming[id] = nil
    end
  end

  local store = Yours.stores[1]

  for id, one in pairs(store or {}) do
    local have = GetItemCount(id) or 0

    if have > 0 then
      Yours.away[id] = nil

      if have < one[1] then
        Put(id, have, one[2])
      end
    else
      Yours.away[id] = Yours.away[id] or now

      if now - Yours.away[id] > GONE then
        Yours.away[id] = nil
        Put(id)
      end
    end
  end

  for _, run in ipairs(news and Yours.ears or {}) do
    run()
  end
end

Yours.away = Yours.away or {}

if not Yours.frame then
  Yours.frame = CreateFrame("Frame")

  hooksecurefunc("TakeInboxItem", function(mail, at) MooYours.Expect(GetInboxItemLink(mail, at or 1), "mail", mail) end)
  hooksecurefunc("AutoLootMailItem", function(mail)
    for at = 1, _G.ATTACHMENTS_MAX_RECEIVE or 16 do
      MooYours.Expect(GetInboxItemLink(mail, at), "mail", mail)
    end
  end)
  hooksecurefunc("BuyMerchantItem", function(index) MooYours.Expect(GetMerchantItemLink(index), "vendor") end)
  hooksecurefunc("BuybackItem", function(index) MooYours.Expect(GetBuybackItemLink(index), "back") end)
end

local since = 0

Yours.frame:RegisterEvent("BAG_UPDATE")
Yours.frame:RegisterEvent("TRADE_ACCEPT_UPDATE")
Yours.frame:SetScript("OnEvent", function(_, event, mine, theirs)
  if event == "BAG_UPDATE" then
    Yours.look = true
  elseif mine == 1 and theirs == 1 then
    for at = 1, _G.MAX_TRADABLE_ITEMS or 6 do
      Yours.Expect(GetTradeTargetItemLink(at), "trade")
    end
  end
end)
Yours.frame:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed

  -- after a change in the bags, and once in a while for what's gone
  if Yours.look and since > 0.1 or since > 5 then
    since, Yours.look = 0, false
    Look()
  end
end)
