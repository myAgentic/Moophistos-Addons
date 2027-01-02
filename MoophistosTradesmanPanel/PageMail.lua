-- The page Mail: everything in the mailbox as one list, by kind, and one click that empties all of it or only one kind.

local _, TP = ...

local UI = TP.UI
local max = math.max
local format, lower = string.format, string.lower

local ROWS, HIGH = 12, 20

local view = {}
local kind = "all"                      -- which kind of mail the list shows
local order, down = "place", false      -- what it's sorted by

local COLORS = { sales = "|cff60e070", buys = "|cff4fa3ff", back = "|cffff9040", support = "|cff7fd0ff", others = "|cffffffff", cod = "|cffffd100" }

function TP.CollectMail(what)
  local ok, why

  if TP.AtMail() then
    ok, why = TP.OpenMail(what, TP.MailDone)
  else
    ok, why = TP.MailFromHere(TP.MailDone)
  end

  if not ok then
    TP.Tell(why, true)
  end
end

local function Words(name)
  for _, one in ipairs(TP.MAIL) do
    if one[1] == name then
      return one[2], one[3]
    end
  end

  return "All mail", "Everything that's in your mailbox."
end

-- what's in some mails, in words: "1,200g and 3 items"
local function Inside(gold, things)
  local parts = {}

  if gold > 0 then
    parts[1] = TP.Money(gold)
  end

  if things > 0 then
    parts[#parts + 1] = TP.Plural(things, "item")
  end

  return table.concat(parts, " and ")
end

-- letters from support are read by somebody, perhaps. So they only go after a question.
local function AskSupport(what, count, inside)
  UI.Ask({ "support", count == 1 and "Empty this letter and throw it away?" or format("Empty %d letters and throw them away?", count) }, format("%s\n\nThen %s from support %s gone, with "
    .. "everything that's written in %s. What doesn't fit into your bags stays, and so does its letter.", inside ~= "" and format("You get %s.", inside) or "There is nothing in "
    .. (count == 1 and "it" or "them") .. ".", count == 1 and "the letter" or "the letters", count == 1 and "is" or "are", count == 1 and "it" or "them"), "Take and throw away",
    function() TP.CollectMail(what) end)
end

local function CollectKind()
  if TP.Mailing() then
    return TP.StopMail()
  elseif kind == "support" and TP.AtMail() then
    local one = TP.Mailbox().kinds.support

    return AskSupport({ kind = "support", delete = true }, one.count, Inside(one.gold, one.things))
  end

  TP.CollectMail(TP.AtMail() and kind ~= "all" and { kind = kind } or nil)
end

-- the agreement with somebody whose mail wants money
local function Deal(one)
  for _, deal in ipairs(TP.Deals()) do
    if lower(deal.owner) == lower(one.sender) and one.link and deal.key == TP.Key(one.link) then
      return deal
    end
  end
end

-- whether a mail that wants money is what you've agreed on
local function Agreed(one)
  local deal = one.kind == "cod" and Deal(one)

  if not deal then
    return ""
  end

  return "  " .. (one.count < deal.count and UI.RED .. format("Only %d of %d in it!|r", one.count, deal.count) or one.cod > deal.offer and UI.ORANGE .. format("You agreed on %s|r", TP.Coins(deal.offer))
    or one.more > 0 and UI.ORANGE .. "Look inside first|r" or UI.GREEN .. "As agreed|r")
end

local function Pay(one)
  local worth = one.link and TP.Costs(TP.Key(one.link))
  local house = worth and worth * one.count
  local dear = house and one.cod > house * 1.2
  local deal = Deal(one)

  UI.Ask({ false, "Pay for this mail?" }, format("%s sends you %s%s%s for %s.%s%s%s", one.sender, one.link and TP.Picture((TP.Key(one.link))) or "", one.link or one.title,
    one.count > 1 and " x" .. one.count or "", TP.Exact(one.cod), one.more > 0 and format("\n\nThere are %d more things in it.", one.more) or "", deal
    and one.count < deal.count and format("\n\n%sOnly %d of the %d that you've agreed on!|r", UI.RED, one.count, deal.count) or "", house
    and format("\n\n%sAt the auction house that costs about %s.%s", dear and UI.ORANGE or "", TP.Coins(house), dear and "|r" or "") or ""), "Pay it", function()
      for _, mail in ipairs(TP.CodMails()) do
        if mail.sender == one.sender and mail.cod == one.cod and mail.subject == one.subject then
          return TP.PayMail(mail, function(ok, why)
            TP.Tell(ok and format("Paid %s to %s.", TP.Money(mail.cod), mail.sender) or why, not ok)
          end)
        end
      end

      TP.Tell("That mail isn't there any more.", true)
    end)
end

-- one mail: paid for, taken out, or read and thrown away
function TP.TakeMail(one)
  if one.kind == "cod" then
    Pay(one)
  elseif one.kind == "support" then
    AskSupport({ only = one, delete = true }, 1, Inside(one.money, one.items))
  else
    TP.CollectMail({ only = one })
  end
end

-- does the page show? A mailbox needs a window, see Mail.lua.
function TP.MailShows()
  return view.page ~= nil and view.page:IsVisible() and true or false
end

local function Icon(mail)
  local key = mail.link and TP.Key(mail.link) or mail.about and TP.FindKey(mail.about)

  return key and TP.Icon(key) or mail.money > 0 and "Interface\\Icons\\INV_Misc_Coin_02" or "Interface\\Icons\\INV_Letter_15"
end

local COLUMNS = { { "title", "What", 26, 262 }, { "word", "From", 296, 132 }, { "money", "Gold", 432, 108, "RIGHT" }, { "days", "Time left", 548, 100, "RIGHT" } }

local function SortBy(name)
  down = order == name and not down or order ~= name and name == "money"
  order = name
end

local function Sorted(mails)
  local shown = {}

  for _, mail in ipairs(mails) do
    if kind == "all" or mail.kind == kind then
      shown[#shown + 1] = mail
    end
  end

  if order ~= "place" then
    table.sort(shown, function(a, b)
      local one, two = a[order], b[order]

      if order == "money" then
        one, two = a.cod > 0 and -a.cod or a.money, b.cod > 0 and -b.cod or b.money
      elseif type(one) == "string" then
        one, two = lower(one), lower(two)
      end

      if one ~= two then
        if down then
          return one > two
        end

        return one < two
      end

      return a.index < b.index
    end)
  end

  return shown
end

local function Left(days)
  return days >= 2 and TP.Plural(math.floor(days), "day") or days > 0 and UI.ORANGE .. TP.Plural(max(1, math.floor(days * 24)), "hour") .. "|r" or ""
end

local function Build(page)
  local options = { { "all", "All", 66, "Everything that's in your mailbox." } }

  for _, one in ipairs(TP.MAIL) do
    options[#options + 1] = { one[1], one[2], 97, one[3] }
  end

  view.page = page
  view.chips = UI.Chips(page, 0, 0, TP.WIDE, function(name)
    kind = name
    view.chosen = nil
  end)
  view.options = options

  local box = UI.Box(page, 0, -26, TP.WIDE, ROWS * HIGH + 26)

  view.box, view.heads = box, {}

  for _, one in ipairs(COLUMNS) do
    view.heads[one[1]] = UI.Sorter(box, one[3], -5, one[4], one[2], one[5], function() SortBy(one[1]) end)
  end

  view.list = UI.List(box, 1, -23, TP.WIDE - 2, ROWS, HIGH, { { 26, 262 }, { 296, 132 }, { 432, 108, "RIGHT" }, { 548, 100, "RIGHT" } }, function(row, mail)
    row.icon:SetTexture(Icon(mail))
    row.text[1]:SetText((mail.link and TP.Colored(mail.title, select(3, GetItemInfo(mail.link))) or mail.title) .. (mail.count > 1 and " x" .. mail.count or "")
      .. (mail.more > 0 and format(" %sand %d more|r", UI.GREY, mail.more) or "") .. Agreed(mail))
    row.text[2]:SetText(COLORS[mail.kind] .. (mail.kind == "cod" and mail.sender or mail.word) .. "|r")
    row.text[3]:SetText(mail.cod > 0 and UI.ORANGE .. "wants|r " .. TP.Money(mail.cod) or mail.money > 0 and TP.Money(mail.money) or "")
    row.text[4]:SetText(Left(mail.days))
  end, function(mail)
    local key = mail.name .. mail.index

    -- a second click opens it
    if view.clicked == key then
      TP.Letter.Read(mail)
    end

    view.clicked, view.chosen = view.clicked ~= key and key or nil, mail
  end)
  view.none = UI.Label(box, "GameFontHighlight", 60, -96, TP.WIDE - 120, "CENTER")
  view.go = UI.Quiet(UI.Push(box, "Open my mailbox", TP.WIDE / 2 - 90, -140, 180, function() TP.CollectMail() end))

  view.take = UI.Quiet(UI.Push(page, "", 0, -297, 180, function() TP.TakeMail(view.chosen) end))
  view.read = UI.Quiet(UI.Push(page, "Read it", 186, -297, 70, function() TP.Letter.Read(view.chosen) end))
  UI.Tip(view.read, "Read it", "Shows what's written in it, and everything that's in it. A second click on a mail does the same.")
  view.money = UI.Quiet(UI.Push(page, "Only the gold", 262, -297, 100, function() TP.CollectMail({ money = true, kind = kind ~= "all" and kind or nil }) end))
  UI.Tip(view.money, "Only the gold", "Takes the gold out and leaves the items where they are. For full bags.")
  view.write = UI.Quiet(UI.Push(page, "Write a letter", TP.WIDE - 104, -297, 104, function() TP.Letter.Write() end))
  UI.Tip(view.write, "Write a letter", "To anybody, with up to twelve things in it, with gold, or with cash on delivery.")
  view.itself = UI.Tick(page, 370, -296, 176, "In place of the game's window", function(on)
    TP.opt.post = on
    TP.HushMail()

    -- without the tick it's there right away
    if not on then
      TP.GameMail(1)
    end
  end)
  UI.Tip(view.itself, "In place of the game's window", "At a mailbox this page opens, and the game's own mail window stays shut. Without the tick that one is back.")

  view.bar = UI.Bar(page)
  view.all = UI.Big(UI.Push(view.bar, "", TP.WIDE - 178, -8, 170, CollectKind))
  view.again = UI.Quiet(UI.Push(view.bar, "Faster: reload", TP.WIDE - 312, -13, 126, TP.MailReload))
  UI.Tip(view.again, "Faster: reload", function()
    return "The game only hands out 50 mails at a time, and the next ones a minute after the last list. After a reload of the interface it does that right away.\n\n"
      .. (TP.Owns("mail") and "I open your mailbox again and go on by myself." or "Click on the mailbox after that, and I go on by myself.")
  end)
  -- what nobody wanted goes to a vendor, see Returns.lua
  view.vend = UI.Quiet(UI.Push(view.bar, "", TP.WIDE - 338, -13, 152, TP.Returns.Click))
  UI.Tip(view.vend, "Expired auctions to a vendor", "Takes everything out of your expired auctions, shows what a vendor pays for it, and sells it with one more click. In that window you can also say that this happens by itself from now on.")
  TP.Letter.Build(page)
end

-- what stays in the mailbox, and why, in one line
local function Stays(box, last)
  local lines = last and last.visit == TP.MailVisit() and box.ready > 0 and TP.MailLeft(last, true) or {}

  if lines[1] then
    return lines[1]
  elseif box.stuck then
    return "The game shows 50 mails at once, and all of these stay. Delete some of them, then the next ones come."
  elseif box.behind > 0 then
    return format("%s more wait behind these. The game shows 50 at a time.", TP.Number(box.behind))
  elseif box.kinds.cod.count > 0 and kind ~= "cod" then
    return TP.Plural(box.kinds.cod.count, "mail wants money and stays", "mails want money and stay") .. "."
  end

  return last and last.visit == TP.MailVisit() and TP.MailSummary(last) or "Mail that wants money always stays."
end

local function RefreshBar(box, work, wait)
  local bar, one = view.bar, box and (kind == "all" and box or box.kinds[kind])
  local picture = "Interface\\Icons\\INV_Letter_15"
  local words, can = TP.Returns.Words()

  view.vend:SetText(words)
  UI.Show(view.vend, not work and (kind == "back" or kind == "all" and can and (TP.AtMail() or TP.Returns.Count() > 0)))
  UI.Enable(view.vend, can)

  if work then
    view.most = max(view.most or 1, box and box.todo or 0, 1)
    bar:Write(box and format("%s left", TP.Plural(box.todo, "mail")) or "One moment...", wait and (wait > 0 and format("The game hands out the next ones in %s.", UI.Time(wait))
      or "The next ones have to come any moment now.") or TP.MailWaits() or TP.MailSummary(work), "", picture)
    view.all:SetText("Stop")
    UI.Show(view.again, wait and wait > 5)

    return UI.Enable(view.all, true)
  end

  view.most = nil
  UI.Show(view.again, false)

  local last = TP.lastMail
  local ready = one and one.ready or 0

  if not box then
    bar:Write(TP.AtMail() and "Looking into your mailbox..." or TP.Owns("mail") and "Your Toolbelt's mailbox works from here" or "Go to any mailbox", last and "Last time: "
      .. TP.MailSummary(last) or "One click takes the gold and items out of all mails.", "", picture)
    view.all:SetText("Collect all mail")

    return UI.Enable(view.all, not TP.AtMail() and TP.Owns("mail"))
  end

  local todo = kind == "all" and box.todo or kind == "support" and one.count or ready + (kind == "sales" and TP.opt.pending and box.notes or 0) + (kind ~= "cod" and box.behind or 0)
  local title = Words(kind)

  local what = "Nothing to collect"

  if kind == "cod" and one.count > 0 then
    what = TP.Plural(one.count, "mail wants", "mails want") .. " money"
  elseif kind == "all" and box.stuck then
    what = TP.Plural(box.behind, "mail is", "mails are") .. " waiting, but the list is full"
  elseif kind == "all" and box.behind > 0 then
    what = TP.Plural(ready + box.behind, "mail") .. " to collect"
  elseif ready > 0 then
    what = format("%s with %s", TP.Plural(ready, "mail"), Inside(one.gold, one.things))
  elseif kind == "support" and one.count > 0 then
    what = TP.Plural(one.count, "letter") .. ", nothing left in " .. (one.count == 1 and "it" or "them")
  elseif box.shown == 0 then
    what = "Your mailbox is empty"
  end

  bar:Write(what, Stays(box, last), one.gold > 0 and not view.vend:IsShown() and TP.Money(one.gold) or "", picture)
  view.all:SetText(kind == "all" and "Collect all mail" or kind == "support" and "Take and throw away" or kind == "cod" and "One by one" or "Collect: " .. title)
  UI.Enable(view.all, kind ~= "cod" and todo > 0)
end

local function Refresh()
  local other = TP.Letter.Refresh()

  for _, part in ipairs({ view.box, view.bar, view.itself, view.write }) do
    UI.Show(part, not other)
  end

  if other then
    view.chips:Set({}, kind)

    for _, part in ipairs({ view.take, view.read, view.money }) do
      UI.Show(part, false)
    end

    return
  end

  local work, wait = TP.Mailing()
  local there, box, mails = TP.AtMail(), TP.Mailbox(), TP.Mails() or {}
  local chips = {}

  for _, one in ipairs(view.options) do
    local count = box and (one[1] == "all" and box.shown + box.behind or box.kinds[one[1]] and box.kinds[one[1]].count) or 0

    chips[#chips + 1] = { one[1], format("%s%s", one[2], count > 0 and " " .. count or ""), one[3], one[4] }
  end

  view.chips:Set(chips, kind)

  local shown, chosen = Sorted(mails), nil

  for _, mail in ipairs(shown) do
    if view.chosen and mail.name == view.chosen.name and mail.money == view.chosen.money and mail.items == view.chosen.items and (not chosen or mail.index == view.chosen.index) then
      chosen = mail
    end
  end

  -- the first one that doesn't want money
  for _, mail in ipairs(chosen and {} or shown) do
    if not chosen and mail.kind ~= "cod" then
      chosen = mail
    end
  end

  view.chosen = chosen or shown[1]
  view.list.selected = view.chosen
  view.list:Set(shown)

  for name, head in pairs(view.heads) do
    head:Paint(order == name)
  end

  view.none:SetText(shown[1] and "" or not there and (TP.Owns("mail") and "Your Toolbelt has a mailbox." or "You see your mail here at any mailbox.") or not box and "Looking into your mailbox..."
    or kind == "all" and "Your mailbox is empty." or "None of this kind.")
  UI.Show(view.go, not there and TP.Owns("mail"))

  local one = view.chosen

  UI.Show(view.take, one)
  UI.Show(view.read, one)
  UI.Enable(view.write, there)
  view.take:SetText(one and (one.kind == "cod" and format("Pay %s and take it", TP.Coins(one.cod)) or one.kind == "support" and "This one, and throw it away" or "Only this one") or "")
  UI.Enable(view.take, one and not work and (one.kind == "support" or one.kind == "cod" and GetMoney() >= one.cod or one.kind ~= "cod" and (one.money > 0 or one.items > 0)))
  UI.Show(view.money, there)
  UI.Enable(view.money, not work and box and kind ~= "cod" and (kind == "all" and box.paid > 0 or kind ~= "all" and box.kinds[kind].gold > 0))
  view.itself:SetChecked(TP.opt.post)
  RefreshBar(box, work, wait)
end

TP.Page({
  name = "mail", title = "Mail",
  about = "Everything in your mailbox by kind, and one click that empties it.",
  icon = "INV_Letter_15", place = 7,
  game = { on = function() return TP.AtMail() end, run = function()
    TP.GameMail(1)
    TP.StepAside("mail")
  end, tip = "The mailbox the way the game shows it, for this once. The tick \"In place of the game's window\" brings it back for good." },
  build = Build,
  refresh = Refresh,
  show = function() TP.Letter.Show() end,
  hide = function() TP.Letter.Hide() end,
  parts = function() return { all = view.all, money = view.money, box = view.box, kinds = { view.page, 0, 2, TP.WIDE, 24 }, take = view.take, vend = view.vend } end,
  news = function()
    local box = TP.Mailbox()
    local count = box and box.ready + box.behind or 0

    -- The game's own sign for new mail stays for a while after everything is out, so at a mailbox it's what's in there that counts
    return box and (count > 0 and UI.GREEN .. count .. "|r" or "") or HasNewMail() and UI.GREEN .. "new|r" or ""
  end,
})

-- A button in the game's own mailbox window does the same, without opening this one. Postal has one in this place already.
local button

TP.On("MAIL_SHOW", function()
  if button or _G.Postal then
    return
  end

  button = UI.Push(InboxFrame, "Collect all mail", 0, 0, 150, function()
    if TP.Mailing() then
      TP.StopMail()
    else
      TP.CollectMail()
    end
  end)
  button:ClearAllPoints()
  button:SetPoint("CENTER", InboxFrame, "TOP", 16, -53)
  button.clock = 0
  button:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if self.clock > 0.3 then
      local box, work = TP.Mailbox(), TP.Mailing()

      self.clock = 0
      self:SetText(work and format("Stop, %d left", box and box.todo or 0) or "Collect all mail")
      UI.Enable(self, work or box and box.todo > 0)
    end
  end)
  UI.Tip(button, "Collect all mail", "Moophisto's Tradesman Panel takes the gold and items out of all mails. Mail that wants money from "
    .. "you stays where it is.")
end)

-- the same for the small bar, in a few words
function TP.MailWords()
  local box, work = TP.Mailbox(), TP.Mailing()
  local count = box and box.ready + box.behind or 0

  if work then
    return format("%d left", box and box.todo or 0)
  elseif box then
    return count > 0 and UI.GREEN .. TP.Plural(count, "mail") .. "|r" or "Empty"
  end

  return HasNewMail() and UI.GREEN .. "New mail|r" or "Nothing new"
end

TP.Lines.mail = function()
  local box = TP.Mailbox()
  local count = box and box.ready + box.behind or 0

  return count > 0 and UI.GREEN .. TP.Plural(count, "mail") .. "|r" or not box and HasNewMail() and UI.GREEN .. "New mail|r" or "Opens all at once"
end
