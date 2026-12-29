-- Direct deals. The auction house keeps a part of every sale, so when buyer and seller trade with each other, both can have more. You
-- see something you want, press a button, and the seller gets one whisper with a fair price: half of that part goes to you, half to
-- them. To trade directly they have to take their auction back, which costs them the deposit, so that's on their side of the sum.
-- They send it by mail with cash on delivery (up to 10,000 gold), or you meet.
--
-- One click is one whisper. Nobody is asked twice a day for the same thing, and nobody gets one after the other.

local _, TP = ...

local max, min = math.max, math.min
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local AGAIN = 86400                     -- seconds until the same seller can be asked for the same thing again
local SELLER = 600                      -- and for anything else
local PAUSE = 3                         -- between two whispers to anybody
local KEEP = 7                          -- days that a deal stays in the list
local LETTERS = 240                     -- the longest line. The game sends 255, but not all of that came through on Ebonhold.
local LEAST = TP.LITTLE                 -- for less than that nobody wants to be bothered

local lastAt = -PAUSE
local noSuch, ignored

-- what the seller gets when somebody buys it at the auction house: the price without the fee, and the deposit back
local function AtHouse(row)
  return TP.Net(row.buyout) + TP.DepositFor(TP.Vendor(row.link), 2, row.count)
end

-- the price that is fair for both
function TP.FairPrice(row)
  return max(1, min(TP.Round((row.buyout + AtHouse(row)) / 2), row.buyout - 1))
end

-- what each of them has from it: you, the seller
function TP.Gains(row, offer)
  return row.buyout - offer, offer - AtHouse(row)
end

local function Deals()
  return TP.realm.asked
end

function TP.DealFor(owner, key, count)
  return Deals()[format("%s/%s/%d", owner or "?", key, count)]
end

-- can this one be asked now? true, or false and why not
function TP.MayAsk(row)
  local now = time()

  if not row.owner then
    return false, "The auction house hasn't said who sells it."
  elseif row.mine then
    return false, "That's yours."
  elseif row.buyout < LEAST then
    return false, format("That's too little to bother somebody with. From %s on it's worth a whisper.", TP.Coins(LEAST))
  elseif AtHouse(row) >= row.buyout then
    return false, "They'd lose more with the deposit than you both could win. Better buy it here."
  end

  local deal = TP.DealFor(row.owner, row.key, row.count)

  if deal and now - deal.when < AGAIN then
    return false, format("You have asked %s about this one %s.", row.owner, TP.Ago(deal.when))
  end

  for _, other in pairs(Deals()) do
    if other.owner == row.owner and now - other.when < SELLER and #(other.replies or {}) == 0 then
      return false, format("You have just asked %s about something else. Give them a moment to answer.", row.owner)
    end
  end

  return true
end

-- The whisper. way: "cod" or "meet". It's shown before it goes out, and can be changed.
function TP.Offer(row, offer, way)
  local _, theirs = TP.Gains(row, offer)
  local thing = row.link .. (row.count > 1 and " x" .. row.count or "")
  local price = gsub(TP.Exact(offer), "|c%x%x%x%x%x%x%x%x(%a)|r", "%1")
  local start = format("Hi! I'd buy your %s for %s, without the auction house.", thing, price)
  local rest = way == "cod" and " Could you mail it with cash on delivery?" or " Could we meet? I can come to Dalaran."

  if theirs <= 0 then
    return start .. rest
  end

  -- a long name leaves less room for the reason
  local long = format(" That's %s more for you than after its %d%% fee, even without the deposit.", TP.Coins(theirs), TP.Cut() * 100 + 0.5)
  local short = format(" That's %s more for you than after its fee.", TP.Coins(theirs))
  local space = LETTERS - #start - #rest

  return start .. (#long <= space and long or #short <= space and short or "") .. rest
end

-- Sends it. Returns true, or false and why not.
function TP.Ask(row, offer, way, text)
  local ok, why = TP.MayAsk(row)

  if not ok then
    return false, why
  elseif GetTime() - lastAt < PAUSE then
    return false, "One moment, not so fast."
  elseif way == "cod" and offer > TP.COD then
    return false, "Cash on delivery only works up to 10,000 gold. Meet the seller for this one."
  end

  text = gsub(text or TP.Offer(row, offer, way), "[\n\r]", " ")

  if #text > LETTERS or match(text, "^%s*$") then
    return false, #text > LETTERS and "That text is too long for a whisper." or "There is no text."
  end

  lastAt = GetTime()
  SendChatMessage(text, "WHISPER", nil, row.owner)
  Deals()[format("%s/%s/%d", row.owner, row.key, row.count)] = { owner = row.owner, key = row.key, count = row.count, name = row.name,
    link = row.link, texture = row.texture, quality = row.quality, buyout = row.buyout, offer = offer, way = way, when = time(),
    state = "asked", replies = {} }
  TP.Changed()

  return true
end

-- the list: those with an answer first, then the newest
function TP.Deals()
  local list = {}

  for id, deal in pairs(Deals()) do
    if not deal.away then
      deal.id = id
      list[#list + 1] = deal
    end
  end

  table.sort(list, function(a, b)
    local first, second = a.state == "answered" and 1 or 2, b.state == "answered" and 1 or 2

    if first ~= second then
      return first < second
    elseif a.when ~= b.when then
      return a.when > b.when
    end

    return a.id < b.id
  end)

  return list
end

-- it worked: what you have saved goes into the sum
function TP.DealDone(deal)
  TP.realm.saved = (TP.realm.saved or 0) + max(0, deal.buyout - deal.offer)
  TP.realm.dealt = (TP.realm.dealt or 0) + 1
  Deals()[deal.id] = nil
  TP.Changed()
end

-- off the list. It's remembered all the same, because nobody is asked twice a day for the same thing.
function TP.DropDeal(deal)
  Deals()[deal.id].away = true
  TP.Changed()
end

-- A mail with cash on delivery that belongs to a deal. The second one is what's wrong with it, if anything is.
function TP.MailFor(deal)
  for _, mail in ipairs(TP.CodMails()) do
    if lower(mail.sender) == lower(deal.owner) and mail.link and TP.Key(mail.link) == deal.key then
      if mail.cod > deal.offer then
        return mail, format("It wants %s, not %s.", TP.Exact(mail.cod), TP.Exact(deal.offer))
      elseif mail.count < deal.count then
        return mail, format("There are only %d of %d in it.", mail.count, deal.count)
      elseif mail.items > 1 then
        return mail, "There is more than one thing in it. Look at it in the mailbox."
      end

      return mail
    end
  end
end

-- somebody writes back
TP.On("CHAT_MSG_WHISPER", function(text, sender)
  local newest

  for _, deal in pairs(Deals()) do
    if sender and lower(deal.owner) == lower(sender) and (not newest or deal.when > newest.when) then
      newest = deal
    end
  end

  -- another addon's messages aren't words
  if newest and type(text) == "string" and not match(text, "^%p*%w+:%S+$") then
    newest.replies[#newest.replies + 1] = text
    newest.new, newest.away = true, nil                   -- until the page Deals has shown it

    if #newest.replies > 6 then
      table.remove(newest.replies, 1)
    end

    if newest.state ~= "answered" then
      newest.state = "answered"
      PlaySound("TellMessage")
      TP.Say("%s has answered about %s. It's under Buy, Direct deals.", newest.owner, newest.link or newest.name or "it")
    end

    TP.Changed()
  end
end)

-- or can't be reached
TP.On("CHAT_MSG_SYSTEM", function(text)
  noSuch = noSuch or ERR_CHAT_PLAYER_NOT_FOUND_S and TP.Pattern(ERR_CHAT_PLAYER_NOT_FOUND_S)
  ignored = ignored or CHAT_IGNORED and TP.Pattern(CHAT_IGNORED)

  if GetTime() - lastAt > 5 or type(text) ~= "string" then
    return
  end

  local name, state = noSuch and match(text, noSuch), "offline"

  if not name then
    name, state = ignored and match(text, ignored), "ignored"
  end

  for _, deal in pairs(Deals()) do
    if name and lower(deal.owner) == lower(name) and deal.state == "asked" and time() - deal.when < 10 then
      deal.state = state

      -- nobody has read that one, so it can go out again later
      if state == "offline" then
        deal.when = deal.when - AGAIN + 300
      end

      TP.Changed()
    end
  end
end)

TP.OnStart(function()
  for id, deal in pairs(Deals()) do
    if time() - (deal.when or 0) > KEEP * 86400 then
      Deals()[id] = nil
    end
  end
end)

TP.STATES = { asked = "No answer yet", answered = "|cff60e070Has answered|r", offline = "|cffff9040Not online|r", ignored = "Ignores you" }
