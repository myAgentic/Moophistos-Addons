-- Mail: takes everything out of the mailbox with one click, or only the sales, only what you've bought, and so on. The gold of sales comes out of several mails in one
-- go, see Grab, and everything else one thing at a time, only when the server has answered for the one before. It never pays for a mail with cash on delivery, and it never throws anything away that has gold
-- or an item in it.
--
-- Three things used to hold it up, and each of them has an answer in here:
-- 1. When a mail is empty, the game asks the server to throw it away, and until that's through the mail is still on the list. Whoever goes on right away asks for the same thing twice,
--    or the game doesn't even listen. So it goes on with another one, and when the game doesn't listen to that it waits until the empty one is gone, see Leaving and Learn.
-- 2. A mailbox can stop answering without a word, for example the Toolbelt's one. Then it opens a new one and goes on, or it says so, see Deaf.
-- 3. The game hands out 50 mails at a time. The next ones come when it's asked for them, sometimes only a minute after the last list. After a reload of the interface it does that at once, see TP.MailReload.
-- 4. With more than 50, the game's own window asks for the whole list again after every single mail. Until that's there the game doesn't listen to anything, and the next one has come in at the end meanwhile. So
--    with 100 letters and more each one took two seconds (a player's report, and the diary in Moophisto's saved file). As long as this one is at it, that window keeps still, see Still.
-- 5. The Toolbelt's mailbox closes after a while, and when that happened while it was waiting for the next 50 they never came, see Finished.

local _, TP = ...

local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local TICK = 0.05                       -- how often it looks whether something has happened
local PATIENCE, LONGEST = 2, 5          -- seconds without an answer until the same thing is asked for once more, and until that's it, as long as nobody knows how quick the server is
local LEAVES = 1.5                      -- so long the game gets to throw an emptied mail away. One with words in it stays.
local BLIND = 1.5                       -- after that, things that the game doesn't know yet are taken without a look at them
local COMES = 7                         -- seconds for a new mailbox from the Toolbelt
local GOES_ON = 180                     -- so long a click on the mailbox makes it go on with the rest
local SHOWN = 50                        -- the game only shows that many mails at once,
local REFRESH = 60                      -- and gets the next ones a minute after the last list,
local LATE = 15                         -- or a bit later
local NEXT = 4                          -- so long the Toolbelt's mailbox gets for the next ones, or longer when the server is slow. They usually come within a second.
local FEW = 15                          -- fewer than that always fit into its list, no matter how much is in them
local SLOW = 3                          -- seconds until the list counts, even if the server hasn't sent a new one
local PLACES = ATTACHMENTS_MAX_RECEIVE or 16
local PAGES, DIARY = 8, 40              -- so many times are in the diary, with so many lines each
local MANY = 6                          -- the gold of so many sales is asked for in one go
local LEARNED = 3 * 86400               -- so long it's remembered that the game doesn't take that. Then it tries once more.
local HOUSE = { sales = true, buys = true, back = true } -- mails of the auction house. There are no letters in them, so the game throws them away when they're empty.
local DEAF = "The mailbox doesn't answer any more. Click on it once more, then I go on with the rest."

local open, opened = false, 0
local listed, behind = nil, 0           -- how many mails the list had when it changed the last time, and how many more there are
local fetched, changes = 0, 0           -- when the last list with new mails in it came, and how often the list has changed
local still                             -- does the game's own window keep still?
local work                              -- what is going on, see TP.OpenMail
local wanted                            -- what to do when a mailbox opens: { at, onDone, what, long = seconds that it stays wanted }

function TP.AtMail()
  return open
end

-- Keeps count of the mails that the game doesn't show yet. Only a new list can bring more of them. A mail that's gone can't, whatever the
-- game says about how many there are.
local function Count()
  local shown, all = GetInboxNumItems()
  local more = max(0, (all or 0) - shown)

  changes = changes + 1

  if not listed or shown > listed then
    -- somebody else has asked for it: another addon, or the game's own window
    if listed and work and not work.since then
      work.fills = 2
    end

    if work and work.since and #work.diary < DIARY then
      work.diary[#work.diary + 1] = format("%.1f the next %d after %.1f s", GetTime() - work.began, shown, GetTime() - work.since)
    end

    behind = shown >= FEW and more or 0
    fetched = GetTime()
  else
    behind = min(behind, more)
  end

  listed = shown
end

-- Right after a mailbox opens, the game still has its list from the last time. The new one comes a moment later.
local function Ready()
  if open and not listed and GetTime() - opened > SLOW then
    Count()
  end

  return open and listed ~= nil
end

-- The kinds of mail, in the order in which the page shows them: { name, words, tip }
TP.MAIL = {
  { "sales", "Sales", "What you've sold at the auction house." },
  { "buys", "Purchases", "What you've bought there, and gold that came back from a bid." },
  { "back", "Expired", "Auctions that nobody wanted, and those that you've taken back." },
  { "support", "Support", "Letters from Customer Support and from GMs. When everything is out of them, they can go, too." },
  { "others", "Players", "Everything from other players, and the rest." },
  { "cod", "Wants money", "You pay for these when you take them out, so I never do that by myself." },
}

-- what a mail from the auction house is about stands in its subject, in the words of the game: { the name of the text, kind, a word for it }
local SUBJECTS = { { "AUCTION_SOLD_MAIL_SUBJECT", "sales", "Sold" }, { "AUCTION_INVOICE_MAIL_SUBJECT", "sales", "Pending" }, { "AUCTION_WON_MAIL_SUBJECT", "buys", "Bought" },
  { "AUCTION_OUTBID_MAIL_SUBJECT", "buys", "Outbid" }, { "AUCTION_EXPIRED_MAIL_SUBJECT", "back", "Expired" }, { "AUCTION_REMOVED_MAIL_SUBJECT", "back", "Taken back" } }
local INVOICES = { seller = 1, seller_temp_invoice = 2, buyer = 3 }

-- kind, a word for it, and the name of the thing that it's about, if that's known
local function Sort(sender, subject, cod, gm, invoice)
  if cod > 0 then
    return "cod", "Wants money"
  elseif gm or sender == GM_EMAIL_NAME or lower(sender) == "customer support" then
    return "support", "Support"
  end

  for index, one in ipairs(SUBJECTS) do
    local text = _G[one[1]]

    one.pattern = one.pattern or type(text) == "string" and TP.Pattern(text) or nil

    local name = one.pattern and match(subject, one.pattern)

    if name or invoice and INVOICES[invoice] == index then
      return one[2], one[3], name
    end
  end

  return "others", sender
end

TP.SortMail = Sort

-- the head of a mail, or nil
local function Head(index)
  local _, _, sender, subject, money, cod, days, items, read, _, _, _, gm = GetInboxHeaderInfo(index)

  if not subject and not sender then
    return nil
  end

  sender, subject, cod = sender or "?", subject or "", cod or 0

  local invoice = (GetInboxInvoiceInfo(index))
  local kind, word, about = Sort(sender, subject, cod, gm, invoice)

  return { sender = sender, subject = subject, money = money or 0, cod = cod, items = items or 0, read = read, gm = gm, days = days or 0, at = GetTime(), kind = kind, word = word, about = about,
    name = format("%s\1%s\1%d", sender, subject, cod), invoice = invoice }
end

-- Is the mail at this place the same one as that? Many have the same sender and subject, but they run out at different times, and the game knows that to the second. Returns its gold and how many things are in it, too.
local function Same(index, head)
  local _, _, sender, subject, money, cod, days, items = GetInboxHeaderInfo(index)

  if (sender or "?") ~= head.sender or (subject or "") ~= head.subject or (cod or 0) ~= head.cod then
    return false
  end

  local less = (head.days - (days or 0)) * 86400

  return less > -3 and less < GetTime() - head.at + 3, money or 0, items or 0
end

-- does this mail belong to what is going on?
local function Meant(head, index)
  if head.cod > 0 then
    return false
  elseif work.only then
    return work.only.index == index and work.only.name == head.name
  end

  return (not work.kind or work.kind == head.kind) and (not work.word or work.word == head.word)
end

-- can this letter go? Only those from support, only when you've said so, and only when nothing is left in them
local function CanGo(head)
  return work.delete and head.kind == "support" and head.money == 0 and head.items == 0
end

-- What is in the mailbox right now, or nil as long as its list is on the way. A mail stays in there when its text is left, so this counts by
-- what's in them: ready: gold or items to collect, paid: those of them with gold, gold and things: all of it together. The others: cod: want
-- money, notes: about pending sales, read and unread: only letters. shown: all that the game shows, behind: how many more there are. todo: what is
-- left to do, for "Collect all mail" or for what's going on. stuck: the list is full with mails that stay, so the next ones can't come. kinds: the same
-- for each kind of mail: { count, ready, gold, things }.
function TP.Mailbox()
  if not Ready() then
    return nil
  end

  local box = { shown = (GetInboxNumItems()), ready = 0, paid = 0, gold = 0, things = 0, cod = 0, notes = 0, read = 0, unread = 0, behind = behind, kinds = {} }
  local mine = 0                        -- how many of them belong to what is going on

  for _, kind in ipairs(TP.MAIL) do
    box.kinds[kind[1]] = { count = 0, ready = 0, gold = 0, things = 0 }
  end

  for index = 1, box.shown do
    local head = Head(index)

    if head then
      local full = head.money > 0 or head.items > 0
      local what = head.cod > 0 and "cod" or full and "ready" or head.invoice == "seller_temp_invoice" and "notes" or head.read and "read" or "unread"
      local kind = box.kinds[head.kind]

      box[what] = box[what] + 1
      kind.count = kind.count + 1

      if what == "ready" then
        box.paid = box.paid + (head.money > 0 and 1 or 0)
        box.gold, box.things = box.gold + head.money, box.things + head.items
        kind.ready, kind.gold, kind.things = kind.ready + 1, kind.gold + head.money, kind.things + head.items
      end

      if work and Meant(head, index) and (work.moneyOnly and head.money > 0 or not work.moneyOnly and (full or what == "notes" and TP.opt.pending) or CanGo(head)) then
        mine = mine + 1
      end
    end
  end

  box.todo = work and mine or box.ready + (TP.opt.pending and box.notes or 0)
  box.stuck = box.todo == 0 and behind > 0 and box.shown >= SHOWN
  box.todo = box.stuck and 0 or box.todo + (work and work.only and 0 or behind)

  return box
end

-- All mails that the game shows, or nil as long as its list is on the way: { { index, kind, word, sender, subject, about, money, cod, days, read, name = what
-- there is to see of it, link, quality, count, more = how many other things are in it, things = { { place, name, link, count }, ... } }, ... }
local list, listAt = nil, 0

function TP.Mails()
  if not Ready() then
    return nil
  elseif list and GetTime() - listAt < 1 then
    return list
  end

  list, listAt = {}, GetTime()

  for index = 1, (GetInboxNumItems()) do
    local mail = Head(index)

    if mail then
      mail.index, mail.things = index, {}

      for place = 1, mail.items > 0 and PLACES or 0 do
        local name, _, count = GetInboxItem(index, place)

        if name then
          mail.things[#mail.things + 1] = { place = place, name = name, link = GetInboxItemLink(index, place), count = count or 1 }
        end
      end

      local first = mail.things[1]

      mail.title = first and first.name or mail.about or mail.subject ~= "" and mail.subject or "A letter"
      mail.link, mail.count, mail.more = first and first.link, first and first.count or 1, max(0, #mail.things - 1)
      list[#list + 1] = mail
    end
  end

  return list
end

-- What didn't work, and why. All mails about a sold item have the same sender and subject, so this counts how many of a kind stay:
-- work.skip[name of the mail, and "money" or a place in it] = { count, reason }. The mailbox is always gone through from behind, so
-- those are the first of their kind on the way, and the others still get their turn.
local function Key(head, what)
  return head.name .. "\1" .. what
end

-- does this one stay? met: how many of each kind have come by in this round. Returns the reason.
local function Skipped(met, key)
  local skip = work.skip[key]

  if skip then
    met[key] = (met[key] or 0) + 1

    return met[key] <= skip.count and skip.reason or nil
  end
end

local function Skip(key, reason)
  local skip = work.skip[key] or { count = 0 }

  skip.count, skip.reason = skip.count + 1, reason
  work.skip[key] = skip
end

-- what a mail of the auction house says about a sale: { name, price, share }, or nil
local function Sale(index)
  local kind, name, _, bid, buyout, _, share = GetInboxInvoiceInfo(index)

  if kind == "seller" and name then
    return { name = name, price = (bid or 0) > 0 and bid or buyout or 0, share = share }
  end
end

-- The next item in a mail that we want and that fits: its place, or nil and why the others stay. unknown: the game doesn't know yet
-- what's in it.
local function NextItem(index, head, met)
  local unknown, why = true, nil

  for place = PLACES, 1, -1 do
    local name, _, count = GetInboxItem(index, place)

    if name then
      local link, reason = GetInboxItemLink(index, place), Skipped(met, Key(head, place))

      unknown = false

      if not reason and link and not TP.Fits(link, count or 1) then
        reason = "full"
      end

      if not reason then
        return place
      end

      why = why or reason
    end
  end

  return nil, why, unknown
end

-- why the gold in a mail stays, or nil when it can be taken
local function GoldStays(head, met)
  return Skipped(met, Key(head, "money")) or GetMoney() + head.money > TP.CAP and "cap" or nil
end

-- the next thing to do: "money", "item", "all", "note" or "wait", the mail, its head, and the place in it. From behind, so that the numbers
-- of the others stay the same when a mail is gone.
local function Next()
  local met, note, dark, waiting = {}, nil, nil, nil
  local only = work.only

  -- a new list can have the one that's meant in another place
  if only and only.index > 0 and (Head(only.index) or only).name ~= only.name then
    only.index = 0

    for index = (GetInboxNumItems()), 1, -1 do
      if Head(index) and Head(index).name == only.name then
        only.index = index
      end
    end
  end

  for index = (GetInboxNumItems()), 1, -1 do
    local head = Head(index)

    if head and Meant(head, index) then
      if head.money > 0 and not GoldStays(head, met) then
        return "money", index, head
      end

      if head.items > 0 and not work.moneyOnly then
        local place, _, unknown = NextItem(index, head, met)

        if place then
          return "item", index, head, place
        elseif unknown and not Skipped(met, Key(head, "all")) then
          dark, waiting = index, head
        end
      elseif not work.moneyOnly and head.items == 0 and head.money == 0 and (head.invoice == "seller_temp_invoice" and TP.opt.pending or CanGo(head))
        and not Skipped(met, Key(head, "note")) then
        note = note or index
      end
    end
  end

  if dark then
    work.dark = work.dark or GetTime()

    if GetTime() - work.dark > BLIND and TP.FreeSlots() > waiting.items then
      return "all", dark, waiting
    elseif GetTime() - work.dark > LONGEST then
      Skip(Key(waiting, "all"), "full")
      work.dark = nil
    end

    return "wait"
  end

  work.dark = nil

  if note then
    return "note", note, Head(note)
  end
end

-- the mails that are still there, and why
local function CountLeft()
  local left, met = {}, {}

  for index = (GetInboxNumItems()), 1, -1 do
    local head = Head(index)
    local reason

    if head and head.cod > 0 then
      reason = not work.kind and not work.only and "cod" or nil
    elseif head and Meant(head, index) then
      reason = head.money > 0 and GoldStays(head, met) or nil

      if head.items > 0 and not work.moneyOnly then
        local _, why, unknown = NextItem(index, head, met)

        reason = reason or why or unknown and (Skipped(met, Key(head, "all")) or "error") or nil
      end
    end

    if reason then
      left[reason] = (left[reason] or 0) + 1
    end
  end

  return left
end

-- A diary of the last times, for the case that it still gets stuck somewhere: numbers and reasons, no names and nothing that's written in a mail. It's in the saved file.
local function Diary(text, ...)
  if #work.diary < DIARY then
    work.diary[#work.diary + 1] = format("%.1f " .. text, GetTime() - work.began, ...)
  end
end

local function KeepDiary(done, why)
  local pages = type(TP.me.mailings) == "table" and TP.me.mailings or {}

  pages[#pages + 1] = format("%d|%s|%s|%s|%d and %d more|%.1f s|%d asked, %.2f s each, slowest %.2f|left %d, %d more|%s|%s", time(), TP.VERSION or "?", done.kind or done.only and "one" or done.moneyOnly
    and "money" or "all", done.belt and "belt" or "box", done.shown, done.more, GetTime() - done.began, done.asks, done.answer or 0, done.slowest, (GetInboxNumItems()) or 0, behind, why or "done",
    table.concat(done.diary, "; "))

  while #pages > PAGES do
    table.remove(pages, 1)
  end

  TP.me.mailings = pages
end

-- As long as this one is at it, the game's own window doesn't ask for the list again after each mail. That's the only thing that it does when a mail has worked, besides lighting up its button for sending.
local function Still(on)
  if not MailFrame then
    return
  elseif on and MailFrame:IsEventRegistered("MAIL_SUCCESS") then
    still = true
    MailFrame:UnregisterEvent("MAIL_SUCCESS")
  elseif not on and still then
    still = nil
    MailFrame:RegisterEvent("MAIL_SUCCESS")

    if _G.SendMailMailButton then
      _G.SendMailMailButton:Enable()
    end
  end
end

local function Stop(why)
  local done = work

  Still(false)

  if done then
    done.money = max(0, GetMoney() - done.before)
    done.left = open and CountLeft() or {}
    done.why = why
    done.running = false
    TP.Safe(KeepDiary, done, why)
    work = nil
    TP.lastMail = done
    TP.Safe(done.onDone, done, why)
  end

  TP.Changed()
end

-- An emptied mail that the game is just throwing away. As long as that isn't through it's still on the list, and the game doesn't listen to anything else.
local function Leaving(ask)
  for index = (GetInboxNumItems()), 1, -1 do
    local same, money, items = Same(index, ask.head)

    if same and money == 0 and items == 0 then
      return true
    end
  end

  return false
end

-- Where the mail that was asked for is by now, and how many like it still have in them what was asked for. With a new list it can be in another place.
local function Where(ask)
  local best, count = nil, 0

  for index = 1, (GetInboxNumItems()) do
    local same, money, items = Same(index, ask.head)

    if same and (ask.kind == "money" and money == ask.head.money or ask.kind == "item" and items > 0 and GetInboxItem(index, ask.place) or ask.kind == "all" and (items > 0 or money > 0) or ask.kind == "note") then
      count = count + 1

      if not best or abs(index - ask.index) < abs(best - ask.index) then
        best = index
      end
    end
  end

  return best, count
end

-- The surest sign: the thing is in your bags, or the gold in your purse
local function Came(ask)
  return ask.item and (GetItemCount(ask.item) or 0) > ask.had or ask.kind == "money" and GetMoney() >= ask.purse + ask.head.money
end

-- how many emptied mails of the auction house are still on the list, on their way out
local function Going()
  local count = 0

  for index = 1, (GetInboxNumItems()) do
    local _, _, _, _, money, cod, _, items = GetInboxHeaderInfo(index)

    if (money or 0) == 0 and (items or 0) == 0 and (cod or 0) == 0 then
      local head = Head(index)

      if head and HOUSE[head.kind] and head.word ~= "Pending" and head.invoice ~= "seller_temp_invoice" then
        count = count + 1
      end
    end
  end

  return count
end

-- How the game takes it here: for how many mails it listens in one go, and whether it wants calm until the emptied ones are gone. Nobody can ask it that, so the first try shows it.
local function Learned()
  local way = TP.realm.mailway

  -- what was learned before 1.6.2 was about the list that came again and again
  if type(way) == "table" and way.still and time() - (tonumber(way.at) or 0) < LEARNED then
    return max(1, min(MANY, floor(tonumber(way.wide) or MANY))), way.calm and true or false
  end

  return MANY, false
end

-- something has just worked this way, so that's how it is
local function Learn()
  local wide, calm = Learned()

  if type(TP.realm.mailway) ~= "table" or not TP.realm.mailway.still or wide ~= work.wide or calm ~= work.calm then
    TP.realm.mailway = { wide = work.wide, calm = work.calm or nil, at = time(), still = true }
  end
end

-- The red words that the game has said since we've asked: "error" (it can go through a moment later), "unique", "full", "cap", or "words" with the game's own ones, when it's something else.
local function Refused(ask)
  if TP.Problem(ask.mark, "ERR_MAIL_DATABASE_ERROR") then
    return "error"
  elseif TP.Problem(ask.mark, "ERR_ITEM_MAX_COUNT") then
    return "unique"
  elseif TP.Problem(ask.mark, "ERR_INV_FULL", "ERR_BAG_FULL") then
    return "full"
  elseif TP.Problem(ask.mark, "ERR_TOO_MUCH_GOLD") then
    return "cap"
  end

  -- something else is only about this mail when nothing comes out of it after all
  local words = GetTime() - ask.at > 0.6 and TP.Scolded(ask.mark)

  if words then
    return "words", words
  end
end

-- has the server done what we asked for? true, false and why not, or nil for "not yet"
local function Answered()
  local ask = work.ask

  if Came(ask) then
    return true
  elseif ask.changes ~= changes then
    -- something has happened with the list
    local index, count = Where(ask)

    ask.changes = changes

    if not index or count < ask.twins then
      return true
    end

    if work.only then
      work.only.index = work.only.index + index - ask.index
    end

    ask.index = index

    local head = ask.kind == "all" and Head(index)

    -- the game takes out one thing after the other
    if head and head.items < ask.items then
      ask.items, ask.at, ask.again = head.items, GetTime(), nil
    end
  end

  local why, words = Refused(ask)

  -- What we've asked for twice and what has come after the first time gets refused the second time. That's no word about this one.
  if why == "error" and GetTime() < (work.twice or 0) then
    ask.mark, work.twice = TP.Mark(), nil
    -- and it says that the first one was only on its way for longer than I've waited
    work.answers, work.answer = max(3, work.answers), max(work.answer or 0, work.took or 0)

    return nil
  elseif why then
    return false, why, words
  end
end

-- How long to wait for an answer until it's asked again, and until that's it. The server's usual time says what's too long.
local function Patience()
  if work.answers < 3 then
    return PATIENCE, LONGEST
  end

  local soon = max(0.8, min(6, work.answer * 4))

  return soon, soon + max(1.4, min(6, work.answer * 6))
end

local function Send(ask)
  ask.mark = TP.Mark()
  TP.taking = GetTime()                 -- the history watches all others that take something out, see History.lua

  if ask.kind == "money" then
    TakeInboxMoney(ask.index)
  elseif ask.kind == "item" then
    TakeInboxItem(ask.index, ask.place)
  elseif ask.kind == "all" then
    AutoLootMailItem(ask.index)
  else
    DeleteInboxItem(ask.index)
  end

  TP.taking = nil
end

-- what we've asked for has happened
local function Got(ask)
  local took = GetTime() - ask.at

  work.took = took

  if not ask.again then
    work.answers, work.answer = work.answers + 1, ((work.answer or took) * min(work.answers, 7) + took) / (min(work.answers, 7) + 1)
  end

  work.slowest = max(work.slowest, took)
  work.items = work.items + (ask.kind == "item" and 1 or ask.kind == "all" and ask.head.items or 0)
  work.notes = work.notes + (ask.kind == "note" and ask.head.kind ~= "support" and 1 or 0)
  work.letters = work.letters + (ask.kind == "note" and ask.head.kind == "support" and 1 or 0)
  work.silent, work.anew, work.dark, work.doubt = 0, 0, nil, nil

  for _, save in ipairs(ask.notes or {}) do
    TP.Safe(save)
  end

  if ask.sale then
    TP.SaveSale(ask.sale.name, ask.sale.price)
    TP.LearnCut(ask.sale.price, ask.sale.share)
    work.sales = work.sales + 1
  end

  work.got = GetTime()

  if work.wide < MANY or work.calm then
    Learn()
  end

  -- the next one can be asked for while this one is thrown away, as long as the game listens to that
  if Leaving(ask) and (work.calm or work.only or not HOUSE[ask.head.kind]) then
    local usual = work.answer or 0.3

    ask.leaves = GetTime() + (ask.head.kind == "others" and max(0.3, min(LEAVES, usual * 3)) or max(LEAVES, min(8, usual * 2.5)))
  end

  TP.Changed()
end

-- on to the next one
local function Through(ask)
  -- the one that was meant is gone, and another one has moved up into its place
  if work.only and (GetInboxNumItems()) < ask.count then
    work.only.index = 0
  end

  work.ask, work.tries = nil, 0
end

-- Nothing comes back any more: the mailbox has gone deaf. The Toolbelt opens a new one, and for all others a click on the mailbox does the same.
local function Deaf()
  work.wide, work.calm = Learned()      -- its last seconds don't say how the game takes it

  if TP.Owns("mail") and work.anew < 2 then
    local ok, _, rest = TP.OpenPart("mail", true)

    if ok or rest then
      Diary(ok and "a new mailbox" or "a new mailbox in a moment")
      work.anew, work.ask, work.tries = work.anew + (ok and 1 or 0), nil, 0
      work.opening = { at = GetTime(), till = GetTime() + (ok and COMES or rest), later = not ok }
      TP.Changed()

      return
    end
  end

  local how, onDone = { money = work.moneyOnly, kind = work.kind, word = work.word, delete = work.delete, only = work.only }, work.onDone

  Stop(DEAF)
  wanted = { at = GetTime(), onDone = onDone, what = how, long = GOES_ON }
end

-- Several at once. Every sale is a mail of its own, and one after the other needs two answers of the server for each of them: for the gold, and for throwing the empty one away. So the gold
-- of a handful is asked for in one go. Whether the game and the server take that shows in how many of them are empty after it, see Grabbed.

-- what tells the mails with gold in them apart. The same ones can be there several times.
local function Purse(index)
  local _, _, sender, subject, money, cod = GetInboxHeaderInfo(index)

  return (money or 0) > 0 and (cod or 0) == 0 and format("%s\1%s\1%.0f", sender or "?", subject or "", money) or nil
end

local function Purses()
  local count = {}

  for index = 1, (GetInboxNumItems()) do
    local key = Purse(index)

    if key then
      count[key] = (count[key] or 0) + 1
    end
  end

  return count
end

-- From behind, like everything else in here. Returns false when there's nothing for it, then it goes on one by one.
local function Grab()
  if work.only or work.wide < 2 then
    return false
  end

  local met, sum, list = {}, GetMoney(), {}

  for index = (GetInboxNumItems()), 1, -1 do
    local head = Head(index)

    if head and head.money > 0 and head.items == 0 and HOUSE[head.kind] and Meant(head, index) and not Skipped(met, Key(head, "money")) and sum + head.money <= TP.CAP then
      sum = sum + head.money
      list[#list + 1] = { index = index, key = Purse(index), head = head, sale = Sale(index) }

      if #list == work.wide then
        break
      end
    end
  end

  if #list < 2 then
    return false
  end

  for _, one in ipairs(list) do
    TP.Safe(function() one.notes = TP.MailNotes("money", one.index) end)
  end

  work.hand = { at = GetTime(), list = list, had = Purses(), purse = GetMoney(), busy = Going() > 0, through = 0, mark = TP.Mark() }
  work.till, work.since, work.asks = nil, nil, work.asks + #list
  TP.taking = GetTime()

  for _, one in ipairs(list) do
    TakeInboxMoney(one.index)
  end

  TP.taking = nil

  return true
end

-- how it went with the handful: waits as long as something still happens
local function Grabbed()
  local hand, now, there = work.hand, GetTime(), Purses()
  local gone, through, gold = {}, 0, GetMoney() - work.hand.purse

  for key, count in pairs(hand.had) do
    gone[key] = max(0, count - (there[key] or 0))
  end

  for _, one in ipairs(hand.list) do
    one.done = (gone[one.key] or 0) > 0

    if one.done then
      gone[one.key], through, gold = gone[one.key] - 1, through + 1, gold - one.head.money
    end
  end

  -- when others like them have come in at the end meanwhile, the list doesn't show it, but the purse does
  for _, one in ipairs(hand.list) do
    if not one.done and gold >= one.head.money then
      one.done, through, gold = true, through + 1, gold - one.head.money
    end
  end

  if through > hand.through then
    hand.through, hand.last, hand.first = through, now, hand.first or now - hand.at
  end

  local _, late = Patience()

  -- when some have come, the others can't be far. Before that the server gets all the time that it ever needs.
  if through < #hand.list and now - (hand.last or hand.at) < (hand.last and max(0.5, hand.first * 2) or late) then
    return
  end

  work.hand = nil
  Diary("gold of %d at once: %d in %.2f s%s", #hand.list, through, now - hand.at, hand.busy and ", with others on their way out" or "")

  for _, one in ipairs(hand.list) do
    if one.done then
      for _, save in ipairs(one.notes or {}) do
        TP.Safe(save)
      end

      if one.sale then
        work.sales = work.sales + 1
        TP.Safe(function()
          TP.SaveSale(one.sale.name, one.sale.price)
          TP.LearnCut(one.sale.price, one.sale.share)
        end)
      end
    end
  end

  if through > 0 then
    work.answers, work.answer = work.answers + through, ((work.answer or hand.first) * min(work.answers, 7) + hand.first) / (min(work.answers, 7) + 1)
    work.slowest = max(work.slowest, hand.first)
    work.got, work.silent, work.anew, work.dark, work.doubt = now, 0, 0, nil, nil
  end

  if through == #hand.list then
    Learn()
  elseif through == 0 and work.silent > 0 then
    Deaf()                              -- twice in a row not a single word
  else
    work.silent = through == 0 and 1 or 0

    if hand.busy and not work.calm then
      work.calm = true
    else
      work.wide = max(1, through)
    end
  end

  TP.Changed()
end

-- Nothing left to do? What didn't work because of the server gets one more chance, it may just have been busy.
local function Again()
  local some, silent = false, work.silent > 0

  if not work.second then
    work.second, work.silent, work.doubt = true, 0, nil

    for key, skip in pairs(work.skip) do
      if skip.reason == "error" then
        work.skip[key], some = nil, true
      end
    end

    -- the last one hasn't answered at all: with a new mailbox it shows whether that was the mail or the mailbox
    if some and silent and TP.Owns("mail") and work.anew < 1 then
      Deaf()
    end
  end

  return some
end

-- What to do when nothing is left on the list. There can be more than the game shows at once: it asks for them until they come. Returns true when that was all.
local function Finished()
  if GetTime() - (work.got or 0) < LONGEST and Going() > 0 then
    return false                        -- the last ones are just leaving. As long as they're there the next ones can't come.
  elseif behind > 0 and not work.only and (GetInboxNumItems()) < SHOWN and GetTime() <= (work.till or GetTime()) + LATE then
    work.till, work.since = work.till or max(GetTime(), fetched + REFRESH), work.since or GetTime()

    if TP.Owns("mail") and GetTime() - work.since > max(NEXT, (work.answer or 0) * 8) and work.anew < 2 then
      -- it may have closed without a word, and a new one has its list right away
      Diary("no next ones after %.0f s", GetTime() - work.since)
      work.till, work.since = nil, nil
      Deaf()
    elseif GetTime() >= (work.again or 0) then
      work.again = GetTime() + 2
      CheckInbox()
    end
  elseif Again() then
    work.till, work.since = nil, nil
  elseif behind > 0 and not work.only and (GetInboxNumItems()) < SHOWN then
    -- there are more, and they don't come
    Deaf()
  else
    return true
  end

  return false
end

-- one look: has something happened, and what's next? Returns false when it's over.
local function Look()
  local ask, now = work.ask, GetTime()

  if now >= (work.paint or 0) then
    work.paint = now + 0.5
    TP.Changed()
  end

  if work.opening then
    if open and opened > work.opening.at then
      work.opening, work.visit = nil, opened            -- it's there, and its list is on the way
    elseif now > work.opening.till and work.opening.later then
      work.opening = nil
      Deaf()
    elseif now > work.opening.till then
      work.opening, work.anew = nil, 2
      Deaf()
    end

    return work ~= nil
  elseif not open then
    Stop("You have closed the mailbox.")
    return false
  elseif not Ready() then
    return true
  end

  if work.hand then
    Grabbed()

    -- not all of them yet, or the mailbox has gone deaf
    if not work then
      return false
    elseif work.hand or work.opening then
      return true
    end
  end

  if ask and ask.leaves then
    if not Leaving(ask) or now > ask.leaves then
      Through(ask)
    end
  elseif ask then
    local ok, reason, words = Answered()
    local soon, late = Patience()

    if ok then
      Got(ask)

      if not ask.leaves then
        Through(ask)
      end
    elseif ok == false then
      -- once more after a moment, then this one stays where it is and the others go on
      Diary("%s %s: %s", ask.head.kind, ask.kind, reason)
      work.ask, work.tries, work.rest, work.silent = nil, work.tries + 1, now + 0.7, 0
      work.words = words or work.words

      if work.tries >= 2 or reason ~= "error" and reason ~= "words" then
        Skip(Key(ask.head, ask.place or ask.kind), reason)
        work.tries, work.rest = 0, 0
      end
    elseif now - ask.at > late then
      Diary("%s %s: no answer", ask.head.kind, ask.kind)
      work.ask, work.tries, work.silent = nil, 0, work.silent + 1

      -- Is it only this one? The next one shows that. When that one stays silent, too, it's the mailbox.
      if work.silent == 1 then
        Skip(Key(ask.head, ask.place or ask.kind), "error")
        work.doubt = Key(ask.head, ask.place or ask.kind)
      else
        if work.doubt then
          work.skip[work.doubt], work.doubt = nil, nil
        end

        Deaf()

        return work ~= nil
      end
    elseif ask.busy and not ask.again and ask.kind ~= "note" and now - ask.at > max(0.5, (work.answer or 0.3) * 2) and Going() == 0 then
      -- the game hasn't listened, because it was throwing the one before away
      ask.again, ask.busy, work.calm = now, nil, true
      Diary("%s %s: not while others are on their way out", ask.head.kind, ask.kind)
      Send(ask)
    elseif now - ask.at > soon and not ask.again and ask.kind ~= "note" then
      ask.again, work.twice = now, now + 8
      Diary("%s %s: asked again", ask.head.kind, ask.kind)
      Send(ask)
    end
  end

  if work.calm and not work.ask and now - (work.got or 0) < LEAVES and Going() > 0 then
    return true
  elseif work.fills and not work.ask and work.got and behind > 0 and (GetInboxNumItems()) < SHOWN and now >= work.rest then
    -- Another addon asks for the whole list after each mail, and until that's there the game doesn't listen. When it doesn't come twice, then nobody does that any more.
    if now - work.got < LEAVES then
      return true
    end

    work.fills, work.got = work.fills > 1 and work.fills - 1 or nil, nil
  elseif not work.ask and now >= work.rest and Grab() then
    work.swept = true
    return true
  elseif work.swept and not work.ask then
    -- The emptied ones lie anywhere on the list, and when they go the others move up. One by one it only begins when that's over.
    if now - (work.got or 0) < LONGEST and Going() > 0 then
      return true
    end

    work.swept = nil
    return true
  elseif not work.ask and now >= work.rest then
    local kind, index, head, place = Next()

    if not kind then
      if Finished() then
        Stop()
        return false
      end
    elseif kind ~= "wait" then
      local link = kind == "item" and GetInboxItemLink(index, place)
      local item = link and tonumber(match(link, "item:(%d+)"))

      work.ask = { kind = kind, index = index, place = place, head = head, items = head.items, at = now, count = (GetInboxNumItems()), item = item, had = item and GetItemCount(item) or 0, purse = GetMoney(), changes = changes, sale = kind == "money" and Sale(index) or nil,
        busy = not work.calm and Going() > 0 or nil }
      work.till, work.since, work.asks = nil, nil, work.asks + 1
      work.ask.twins = max(1, (select(2, Where(work.ask))))

      if kind ~= "note" then
        TP.Safe(function() work.ask.notes = TP.MailNotes(kind, index, place) end)
      end

      Send(work.ask)
    end
  end

  return true
end

local function Step()
  if not work then
    return
  end

  local mine, goes = work, false

  -- A mistake in here must not leave it standing around for ever: that one mail stays, and the others go on.
  if not TP.Safe(function() goes = Look() end) and work == mine then
    work.broken = (work.broken or 0) + 1
    goes = work.broken < 5

    if work.ask then
      Skip(Key(work.ask.head, work.ask.place or work.ask.kind), "error")
      work.ask, work.tries = nil, 0
    end

    if not goes then
      Stop("Something went wrong with a mail, so I've stopped.")
    end
  end

  if goes and work == mine then
    TP.After(TICK, Step)
  end
end

-- Takes everything, or only a part of it. what: nil or { money = true: leaves the items where they are, kind = only this kind of mail, word = only those with
-- this word for it, like "Expired", delete = true: letters from support go when they're empty, only = one of TP.Mails() }. onDone(work, why): work has money, items, sales, notes and letters, and left, that's a
-- table of reasons with the number of mails: "cod", "full", "unique", "cap", "words" or "error".
function TP.OpenMail(what, onDone)
  if not open then
    return false, "Open a mailbox first."
  elseif work then
    return false, "I'm already at it."
  end

  what = what or {}
  wanted = nil

  local wide, calm = Learned()

  work = { running = true, wide = wide, calm = calm, before = GetMoney(), items = 0, sales = 0, notes = 0, letters = 0, tries = 0, rest = 0, skip = {}, moneyOnly = what.money, kind = what.kind, word = what.word,
    delete = what.delete, only = what.only and { index = what.only.index, name = what.only.name }, visit = opened, onDone = onDone or function() end, began = GetTime(), asks = 0, answers = 0, slowest = 0,
    silent = 0, anew = 0, diary = {}, shown = (GetInboxNumItems()), more = behind, belt = TP.Owns("mail") }
  Still(true)
  Step()
  TP.Changed()

  return true
end

function TP.StopMail()
  Stop("Stopped.")
end

-- What is going on, or nil. The second one: for how many seconds it still waits for the next mails.
function TP.Mailing()
  if work then
    work.money = max(0, GetMoney() - work.before)
  end

  return work, work and work.till and max(0, floor(work.till - GetTime())) or nil
end

-- what holds it up right now, in words, or nil when it isn't held up
function TP.MailWaits()
  local ask = work and work.ask

  if not work then
    return nil
  elseif work.opening then
    return "The mailbox has stopped answering, so I'm opening a new one..."
  elseif not Ready() then
    return "Looking into your mailbox..."
  elseif ask and not ask.leaves and GetTime() - ask.at > PATIENCE then
    return "The server takes its time with this one..."
  end
end

local REASONS = {
  cod = { "wants money (cash on delivery)", "want money (cash on delivery)" },
  full = { "doesn't fit into your bags", "don't fit into your bags" },
  unique = { "has something that you can only have one of", "have something that you can only have one of" },
  cap = { "has more gold than you can carry", "have more gold than you can carry" },
  error = { "didn't open because of a problem on the server", "didn't open because of a problem on the server" },
  words = { "stays, and the game says", "stay, and the game says" },
}

-- one line about what has been taken
function TP.MailSummary(done)
  local parts = {}

  if done.money > 0 then
    parts[1] = TP.Money(done.money)
  end

  if done.items > 0 then
    parts[#parts + 1] = TP.Plural(done.items, "item")
  end

  local text = #parts > 0 and "Got " .. table.concat(parts, " and ") .. "." or "There was nothing to take."

  if done.sales > 0 then
    text = format("%s %s in there.", text, TP.Plural(done.sales, "sale"))
  end

  if done.notes > 0 then
    text = format("%s %s thrown away.", text, TP.Plural(done.notes, "note about a pending sale", "notes about pending sales"))
  end

  if (done.letters or 0) > 0 then
    text = format("%s %s from support thrown away.", text, TP.Plural(done.letters, "letter"))
  end

  return text
end

-- And one for each reason why something stays. now: only what can't be seen in the mailbox itself, see TP.Mailbox.
function TP.MailLeft(done, now)
  local lines = {}

  for reason, words in pairs(REASONS) do
    local count = done.left[reason]

    if count and not (now and reason == "cod") then
      lines[#lines + 1] = format(reason == "words" and "%s %s: %s" or "%s %s.", TP.Plural(count, "mail"), words[count == 1 and 1 or 2], done.words or "")
    end
  end

  table.sort(lines)

  return lines
end

-- mails that want money: { index, sender, subject, cod, items, place, link, count }
function TP.CodMails()
  local list = {}

  for index = 1, Ready() and (GetInboxNumItems()) or 0 do
    local head = Head(index)

    if head and head.cod > 0 and head.items > 0 then
      local mail = { index = index, sender = head.sender, subject = head.subject, cod = head.cod, items = head.items }

      for place = PLACES, 1, -1 do
        local name, _, count = GetInboxItem(index, place)

        if name then
          mail.place, mail.link, mail.count, mail.name = place, GetInboxItemLink(index, place), count or 1, name
        end
      end

      list[#list + 1] = mail
    end
  end

  return list
end

-- Pays for a mail and takes what is in it, only ever after a click. done(ok, why)
function TP.PayMail(mail, done)
  local head = open and Head(mail.index)

  if not head or head.cod ~= mail.cod or head.sender ~= mail.sender or not mail.place then
    return done(false, "That mail isn't there any more.")
  elseif GetMoney() < mail.cod then
    return done(false, "You don't have enough gold.")
  end

  local since, before = TP.Mark(), GetMoney()

  TakeInboxItem(mail.index, mail.place)
  TP.Wait(6, function()
    if GetMoney() <= before - mail.cod then
      return true
    end

    local problem = TP.Problem(since, "ERR_INV_FULL", "ERR_ITEM_MAX_COUNT", "ERR_NOT_ENOUGH_MONEY", "ERR_MAIL_DATABASE_ERROR")

    if problem then
      return false, problem
    end
  end, done)
end

-- With the Toolbelt's mailbox: opens it and takes everything. Returns false and why not.
function TP.MailFromHere(onDone, what)
  if open then
    return TP.OpenMail(what, onDone)
  end

  local ok, why = TP.OpenPart("mail")

  wanted = ok and { at = GetTime(), onDone = onDone, what = what } or nil

  return ok, why
end

-- The same without anything on the screen, for MooMoney: opens the Toolbelt's mailbox, takes what's meant, and closes it again. done(work or nil, why). Returns false and why not, and in how many seconds it can.
local trip                              -- { meant = you've gone to a mailbox yourself in the meantime }

function TP.MailTrip(what, done)
  if open or work or trip then
    return false, "One moment, your mailbox is open."
  end

  local ok, why, wait = TP.OpenPart("mail", true)

  if not ok then
    return false, why, wait
  end

  local mine, theirs = {}, MailFrame and MailFrame:IsEventRegistered("MAIL_SHOW")

  local function Back(...)
    trip = nil

    if theirs then
      MailFrame:RegisterEvent("MAIL_SHOW")
    end

    done(...)
  end

  if theirs then
    MailFrame:UnregisterEvent("MAIL_SHOW")
  end

  trip = mine
  wanted = { at = GetTime(), what = what, onDone = function(one, problem)
    if not mine.meant then
      CloseMail()
    end

    Back(one, problem)

    if mine.meant then
      TP.Go("mail")
    end
  end }
  TP.Wait(8, function()
    return open or nil
  end, function(there)
    if not there then
      wanted = nil
      Back(nil, "The mailbox didn't open.")
    end
  end)

  return true
end

-- is it open only for such a trip?
function TP.MailTripping()
  return trip ~= nil and not trip.meant
end

-- The game hands out the next mails a minute after the last list. When the interface has been loaded anew it has no list at all, so it gets one right away. It goes on by itself after that, with the
-- Toolbelt's mailbox, and for everybody else with a click on the mailbox.
function TP.MailReload()
  TP.me.mailagain = { at = time(), kind = work and work.kind, money = work and work.moneyOnly }
  ReloadUI()
end

TP.OnStart(function()
  local job, tries = TP.me.mailagain, 0

  TP.me.mailagain = nil

  if type(job) ~= "table" or time() - (tonumber(job.at) or 0) > GOES_ON then
    return
  end

  wanted = { at = GetTime(), onDone = TP.MailDone, what = { kind = job.kind, money = job.money }, long = GOES_ON }

  local function Try()
    local owns = TP.Owns("mail")

    tries = tries + 1

    if open or work or not wanted then
      return
    elseif owns and TP.OpenPart("mail", true) or owns == false or tries > 15 then
      if not owns then
        TP.Tell("Click on the mailbox, then I go on with the rest of your mail.")
      end
    else
      TP.After(1, Try)                  -- the server hasn't said yet what you own
    end
  end

  TP.After(1.5, Try)
end)

-- The game's own mail window stays shut, the page Mail takes its place. It opens when it hears that there's a mailbox, so it doesn't hear that any more. Without the tick
-- on the page it's back.
local hushed = false
local came = false                      -- the panel has come up by itself, so it also goes by itself
local unseen = 0                        -- for how many looks nothing of this mailbox has been on the screen

function TP.HushMail()
  if not MailFrame then
    return
  elseif TP.opt.post and MailFrame:IsEventRegistered("MAIL_SHOW") then
    hushed = true
    MailFrame:UnregisterEvent("MAIL_SHOW")
  elseif not TP.opt.post and hushed then
    hushed = false
    MailFrame:RegisterEvent("MAIL_SHOW")
  end
end

-- Another addon may show it all the same. When it's hidden it closes the mailbox, so this once it must not notice that.
local function PutAway()
  if MailFrame and MailFrame:IsShown() then
    local script = MailFrame:GetScript("OnHide")

    MailFrame:SetScript("OnHide", nil)
    HideUIPanel(MailFrame)
    MailFrame:SetScript("OnHide", script)
  end
end

-- the game's own window after all. tab: 1 is what you've got, 2 a new letter
function TP.GameMail(tab)
  if open and MailFrame then
    ShowUIPanel(MailFrame)
    MailFrameTab_OnClick(nil, tab or 1)
  end
end

-- is there anything on the screen that needs the mailbox? Without the game's window nobody else would close it.
local function Seen()
  return MailFrame and MailFrame:IsShown() or TP.Visible() or TP.IsOut("mail") or #TP.Windows() > 0 or _G.MooHerdTip and _G.MooHerdTip:IsShown() or false
end

local function Watch()
  if not open or not TP.opt.post then
    return
  end

  unseen = (work or Seen()) and 0 or unseen + 1

  if unseen >= 2 then
    CloseMail()
  else
    TP.After(0.5, Watch)
  end
end

TP.On("MAIL_SHOW", function()
  local job, again, goes = wanted, open, work ~= nil

  open, opened, listed, behind, wanted, list, unseen = true, GetTime(), nil, 0, nil, nil, 0
  TP.Changed()

  if trip then
    trip.meant = again and true or trip.meant
    CheckInbox()
  elseif not TP.opt.post and hushed then
    -- the tick has gone since the last time
    TP.HushMail()
    TP.GameMail(1)
    CheckInbox()
  elseif TP.opt.post then
    TP.HushMail()
    PutAway()
    -- what the game's window does when it opens
    CheckInbox()

    if IsInGuild() and GetNumGuildMembers() == 0 then
      GuildRoster()
    end

    if not again then
      TP.After(0.5, Watch)
    end
  end

  if goes then
    return                              -- a new one for what's going on, see Deaf
  elseif job and GetTime() - job.at < (job.long or 12) then
    TP.After(0.1, function() TP.OpenMail(job.what, job.onDone) end)

    if not job.long then
      return
    end
  end

  if TP.opt.post and not (_G.MooHerdTip and _G.MooHerdTip:IsShown()) then
    if TP.IsOut("mail") or TP.opt.mailout and not TP.Shows("mail") then
      came = came or not TP.IsOut("mail")
      TP.PopOut("mail")
    else
      came = came and again or not TP.Visible() and not TP.IsOut("mail")
      TP.Go("mail")
    end

    -- nobody may stand in front of a mailbox without a window for it
    if not TP.MailShows() then
      TP.GameMail(1)
    end
  end
end)

TP.On("MAIL_CLOSED", function()
  -- the old one goes when the Toolbelt opens a new one
  if work and work.opening then
    open = false
    return
  end

  local alone, out = came and open and TP.Current() == "mail" and not TP.IsOut("mail"), TP.IsOut("mail")

  open = false

  -- the small bar stays for whoever can open the mailbox with it
  if out and TP.IsSmall("mail") and TP.Owns("mail") then
    TP.Changed()
    return
  elseif out and came then
    TP.PutBack("mail")
  end

  came = false
  TP.Changed()

  if alone then
    TP.Close()
  end
end)

TP.On("PLAYER_LOGIN", TP.HushMail)

TP.On("MAIL_INBOX_UPDATE", function()
  list = nil

  if open then
    Count()
  end

  TP.Changed()
end)

-- since when the mailbox is open, to tell this visit from an earlier one
function TP.MailVisit()
  return open and opened or nil
end
