-- The pages Mail and Gold

local _, TP = ...

local UI = TP.UI
local max = math.max
local format = string.format

local mail = {}

local function Collect(moneyOnly)
  if not TP.AtMail() and not moneyOnly then
    local ok, why = TP.MailFromHere(TP.MailDone)

    if not ok then
      TP.Tell(why, true)
    end

    return
  end

  local ok, why = TP.OpenMail(moneyOnly, TP.MailDone)

  if not ok then
    TP.Tell(why, true)
  end
end

local function Pay()
  local one = mail.chosen
  local worth = one.link and TP.Fair(TP.Key(one.link))
  local house = worth and worth * (one.count or 1)
  local note = house and format("\n\n%sAt the auction house that costs about %s.%s", one.cod > house * 1.2 and UI.ORANGE or "", TP.Coins(house),
    one.cod > house * 1.2 and "|r" or "") or ""

  UI.Ask("Pay for this mail?", format("%s sends you %s%s%s for %s.%s", one.sender, one.link and TP.Picture(TP.Key(one.link)) or "", one.link
    or one.subject, one.count and one.count > 1
    and " x" .. one.count or "", TP.Exact(one.cod), one.items > 1 and format("\n\nThere are %d different things in it.", one.items) or "") .. note,
    "Pay it", function()
      TP.PayMail(one, function(ok, why)
        TP.Tell(ok and format("Paid %s to %s.", TP.Money(one.cod), one.sender) or why, not ok)
      end)
    end)
end

local function BuildMail(page)
  mail.all = UI.Push(page, "Collect all mail", 0, -1, 160, function() Collect(false) end)
  mail.money = UI.Quiet(UI.Push(page, "Only the gold", 168, -1, 120, function() Collect(true) end))
  mail.stop = UI.Quiet(UI.Push(page, "Stop", 296, -1, 80, TP.StopMail))

  local box = UI.Box(page, 0, -34, TP.WIDE, 146)

  mail.box = box
  mail.title = UI.Label(box, "GameFontNormal", 14, -12, 640)
  mail.text = UI.Label(box, "GameFontHighlightSmall", 14, -34, 640)
  mail.bar = UI.Progress(box, 14, -124, 648)

  local cod = UI.Box(page, 0, -188, TP.WIDE, 184)

  mail.cod = cod
  UI.Label(cod, "GameFontNormal", 14, -10, 500):SetText("Mail that wants money")
  mail.list = UI.List(cod, 1, -30, TP.WIDE - 2, 6, 19, { { 24, 230 }, { 262, 120 }, { 386, 90, "RIGHT" }, { 492, 168 } },
    function(row, one)
      local deal

      for _, other in ipairs(TP.Deals()) do
        if string.lower(other.owner) == string.lower(one.sender) and one.link and other.key == TP.Key(one.link) then
          deal = other
        end
      end

      row.icon:SetTexture(one.link and select(10, GetItemInfo(one.link)) or "Interface\\Icons\\INV_Letter_15")
      row.text[1]:SetText((one.link and TP.Colored(one.name, select(3, GetItemInfo(one.link))) or one.subject)
        .. (one.count and one.count > 1 and " x" .. one.count or ""))
      row.text[2]:SetText(one.sender)
      row.text[3]:SetText(TP.Exact(one.cod))
      row.text[4]:SetText(deal and (one.cod > deal.offer and UI.ORANGE .. format("You agreed on %s|r", TP.Coins(deal.offer))
        or (one.count or 1) < deal.count and UI.RED .. format("Only %d of %d in it!|r", one.count or 1, deal.count)
        or one.items > 1 and UI.ORANGE .. "Look inside first|r" or UI.GREEN .. "As agreed|r") or "")
    end, function(one)
      mail.chosen = one
    end)
  mail.none = UI.Label(cod, "GameFontHighlightSmall", 100, -76, TP.WIDE - 200, "CENTER")
  mail.pay = UI.Quiet(UI.Push(cod, "", 10, -153, 200, Pay))
  mail.word = UI.Label(cod, "GameFontHighlightSmall", 222, -158, 440)
end

-- what the mailbox has for you, in one line
local function MailTitle(box, work)
  if not TP.AtMail() then
    return TP.Owns("mail") and "Your Toolbelt's mailbox opens from here" or "Go to a mailbox"
  elseif not box then
    return "Looking into your mailbox..."
  elseif work then
    return format("%s left", TP.Plural(box.todo, "mail"))
  elseif box.stuck then
    return format("%s waiting, but the list is full", TP.Plural(box.behind, "mail is", "mails are"))
  elseif box.ready + box.behind > 0 then
    return format("%s to collect", TP.Plural(box.ready + box.behind, "mail"))
  end

  return box.shown > 0 and "Nothing to collect" or "Your mailbox is empty"
end

-- what is in it, and what stays, as lines
local function MailLines(box, last)
  local lines, inside = {}, {}

  local function Add(count, one, more)
    if count > 0 then
      lines[#lines + 1] = format("%s %s", TP.Plural(count, "mail"), count == 1 and one or more)
    end
  end

  if last then
    lines[1] = "Last time: " .. TP.MailSummary(last)
  end

  if box.gold > 0 then
    inside[1] = TP.Money(box.gold)
  end

  if box.things > 0 then
    inside[#inside + 1] = TP.Plural(box.things, "item")
  end

  if #inside > 0 then
    lines[#lines + 1] = format("%s in there.", table.concat(inside, " and "))
  end

  -- what didn't work a moment ago
  for _, line in ipairs(last and last.visit == TP.MailVisit() and box.ready > 0 and TP.MailLeft(last, true) or {}) do
    lines[#lines + 1] = line
  end

  Add(box.cod, "wants money, see below.", "want money, see below.")
  Add(box.gm, "is from a GM, open that one yourself.", "are from a GM, open those yourself.")
  Add(box.notes, "is only a note about a pending sale. The gold comes later.", "are only notes about pending sales. The gold comes later.")
  Add(box.read, "is a letter that you've read already, with nothing to take out.", "are letters that you've read already, with nothing to take out.")
  Add(box.unread, "is a letter that you haven't read yet.", "are letters that you haven't read yet.")

  if box.stuck then
    lines[#lines + 1] = "The game shows 50 mails at once, and all of these stay. Delete some of them, then the next ones come."
  elseif box.behind > 0 then
    lines[#lines + 1] = "The game doesn't show all of them at once. The others come within a minute, and I go on by myself."
  end

  return table.concat(lines, "\n")
end

local ABOUT = "One click takes the gold and items out of all mails, one after the other. Mail that wants money from you stays where it is."

local function RefreshMail()
  local work, wait = TP.Mailing()
  local there, last, box = TP.AtMail(), TP.lastMail, TP.Mailbox()
  local todo = box and box.todo or 0

  UI.Enable(mail.all, not work and (there and todo > 0 or not there and TP.Owns("mail")))
  UI.Enable(mail.money, not work and box and (box.paid > 0 or box.behind > 0 and not box.stuck))
  UI.Show(mail.stop, work)
  UI.Show(mail.bar, work)
  mail.title:SetText(MailTitle(box, work))

  if work then
    -- the most that there was to do is what the bar counts from
    mail.most = max(mail.most or 1, todo, 1)
    mail.bar:SetValue(1 - todo / mail.most)
    mail.text:SetText(box and TP.MailSummary(work) .. (wait and format("\n\nThe game only shows 50 mails at once. The next ones come within "
      .. "a minute. I'll go on by myself, %s left to wait.", UI.Time(wait)) or "") or "")
  elseif box then
    local lines = MailLines(box, last)

    mail.most = nil
    mail.text:SetText(lines ~= "" and lines or ABOUT)
  else
    local lines = last and not there and TP.MailLeft(last) or {}

    mail.most = nil
    mail.text:SetText(there and "" or last and format("Last time: %s%s", TP.MailSummary(last), #lines > 0 and "\n\nWhat's still there:\n"
      .. table.concat(lines, "\n") or "") or ABOUT)
  end

  local list, chosen = TP.CodMails(), nil

  for _, one in ipairs(list) do
    if mail.chosen and one.sender == mail.chosen.sender and one.cod == mail.chosen.cod and one.subject == mail.chosen.subject then
      chosen = one
    end
  end

  mail.chosen = chosen or list[1]
  mail.list.selected = mail.chosen
  mail.list:Set(list)
  mail.none:SetText(#list > 0 and "" or there and "None." or "You see them here at a mailbox.")
  UI.Show(mail.pay, mail.chosen)
  mail.pay:SetText(mail.chosen and format("Pay %s and take it", TP.Money(mail.chosen.cod)) or "")
  UI.Enable(mail.pay, mail.chosen and not work and GetMoney() >= mail.chosen.cod)
  mail.word:SetText(mail.chosen and GetMoney() < mail.chosen.cod and UI.ORANGE .. "You don't have enough gold for this one.|r" or "")
end

TP.Page({
  name = "mail", title = "Mail",
  about = "Empties the whole mailbox with one click. Mail that wants money stays.",
  icon = "INV_Letter_15", place = 7,
  build = BuildMail,
  refresh = RefreshMail,
  parts = function() return { all = mail.all, money = mail.money, box = mail.box, cod = mail.cod } end,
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
      Collect(false)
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

-- Gold

local gold = { ticks = {} }

local function BuildGold(page)
  local box = UI.Box(page, 0, 0, 372, TP.HIGH)

  gold.box = box
  UI.Label(box, "GameFontNormal", 12, -10, 300):SetText("Your characters")
  gold.list = UI.List(box, 1, -34, 370, 13, 20, { { 14, 150 }, { 166, 100, "RIGHT" }, { 276, 74, "RIGHT" } }, function(row, one)
    local color = RAID_CLASS_COLORS[one.class or ""]

    row.icon:SetTexture(nil)
    row.text[1]:SetText(color and format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, one.name) or one.name)
    row.text[2]:SetText(one.money and TP.Money(one.money) or UI.GREY .. "?|r")
    row.text[3]:SetText(UI.GREY .. (one.me and "you" or one.seen and TP.Ago(one.seen) or "") .. "|r")
  end, function(one, which)
    -- for characters that don't exist any more
    if which == "RightButton" and one.person and not one.me then
      UI.Ask("Take this one off the list?", format("%s, with everything this panel knows about it. The next time you log in with it, it's "
        .. "back.", one.name), "Take it off", function() TP.realm.people[one.name] = nil end)
    end
  end)
  gold.sum = { UI.Label(box, "GameFontNormal", 14, -314, 150), UI.Label(box, "GameFontNormal", 150, -314, 118, "RIGHT") }
  gold.sum[1]:SetText("All your gold")
  gold.warn = UI.Label(box, "GameFontHighlightSmall", 14, -338, 346)

  local right = UI.Box(page, 382, 0, 294, TP.HIGH)

  gold.right = right
  UI.Label(right, "GameFontNormal", 14, -10, 260):SetText("Warband bank")
  gold.bank = UI.Label(right, "GameFontHighlightSmall", 14, -30, 266)
  gold.name = UI.Label(right, "GameFontNormalSmall", 14, -82, 266)
  gold.keep = UI.Count(right, 20, -98, 64, 6, function(text)
    local number = tonumber(text)

    -- the same as everybody else: no rule of its own
    TP.me.keep = number and number ~= TP.opt.keep and number or nil
    TP.Turn()
  end)
  UI.Label(right, "GameFontHighlightSmall", 92, -103, 60):SetText("gold")
  gold.move = UI.Push(right, "", 14, -130, 266, function()
    local ok, why = TP.BankFromHere()

    if not ok then
      TP.Tell(why, true)
    end
  end)
  gold.why = UI.Label(right, "GameFontHighlightSmall", 14, -156, 266)
  gold.much = UI.Count(right, 20, -188, 64, 6, function() end)
  gold.much:SetText("1000")
  UI.Label(right, "GameFontHighlightSmall", 92, -193, 30):SetText("gold")
  gold.take = UI.Quiet(UI.Push(right, "Take it out", 130, -187, 150, function()
    local ok, why = TP.TakeGold((tonumber(gold.much:GetText()) or 0) * 10000)

    if not ok then
      TP.Tell(why, true)
    end
  end))

  for index, one in ipairs({
    { "deposit", "Put it away by itself when a bank opens" },
    { "fill", "And fill up when there is less" },
    { "shut", "Then close the bank again" },
    { "anywhere", "Toolbelt's bank: also after collecting mail" },
  }) do
    gold.ticks[one[1]] = UI.Tick(right, 14, -230 - (index - 1) * 24, 240, one[2], function(on)
      TP.opt[one[1]] = on
      TP.Turn()
    end)
  end
end

local function RefreshGold()
  local list, sum = TP.Everybody()
  local bank, more = TP.Warband(), TP.Surplus()
  local can = TP.AtBank() or TP.Owns("bank")

  table.insert(list, 1, { name = UI.GOLD .. "Warband bank|r", money = bank.gold, seen = bank.seen })
  gold.list:Set(list)
  gold.sum[2]:SetText(TP.Money(sum))
  gold.warn:SetText(TP.NearCap() and UI.ORANGE .. "A character can't carry more than 214,748 gold. Put some of it away!|r"
    or "A character can carry 214,748 gold, the Warband bank holds more. A right-click takes a deleted one off the list.")
  gold.bank:SetText(not TP.HasWarband() and "Ebonhold's Warband bank isn't there. Is Ebonhold's own addon switched on?"
    or not bank.seen and "Open a bank once, then I know what's in it." or not bank.open
    and "It isn't unlocked yet. That costs 1,000 gold once, at any bank." or format("%s in there, seen %s. All your characters share it.",
      TP.Money(bank.gold), TP.Ago(bank.seen)))
  gold.name:SetText(format("%s keeps", TP.name))
  UI.Enable(gold.take, can and bank.open ~= false and (bank.gold or 0) >= 10000)
  gold.move:SetText(more >= 0 and more < 10000 and "Nothing to put away" or more >= 0 and format("Put %s away", TP.Money(max(0, more))) or format("Get %s", TP.Money(-more)))
  UI.Enable(gold.move, can and bank.open ~= false and (more >= 10000 or more <= -10000 and (bank.gold or 0) >= 10000))
  gold.why:SetText(not can and "Go to a bank for this. With the Toolbelt's bank it works from anywhere."
    or more <= -10000 and bank.seen and bank.open and (bank.gold or 0) < 10000 and "The Warband bank is empty."
    or TP.AtBank() and "" or "Your Toolbelt's bank opens for a moment and closes again.")
  UI.Enable(gold.ticks.shut, TP.opt.deposit or TP.opt.fill)

  for name, tick in pairs(gold.ticks) do
    tick:SetChecked(TP.opt[name])
  end
end

TP.Page({
  name = "gold", title = "Gold",
  about = "The gold of all your characters, and the Warband bank.",
  icon = "INV_Misc_Coin_01", place = 8,
  build = BuildGold,
  refresh = RefreshGold,
  show = function() gold.keep:SetText(tostring(TP.me.keep or TP.opt.keep)) end,
  parts = function()
    return { list = gold.box, bank = { gold.right, 4, -4, 286, 72 }, keep = { gold.right, 6, -76, 282, 48 }, move = gold.move,
      take = { gold.right, 8, -182, 278, 32 }, ticks = { gold.right, 8, -224, 278, 106 } }
  end,
  news = function() return TP.NearCap() and UI.ORANGE .. "full|r" or "" end,
})

TP.Lines.mail = function()
  local box = TP.Mailbox()
  local count = box and box.ready + box.behind or 0

  return TP.NearCap() and UI.ORANGE .. "Almost full|r" or count > 0 and UI.GREEN .. TP.Plural(count, "mail") .. "|r" or not box and HasNewMail() and UI.GREEN .. "New mail|r" or format("%s in all",
    TP.Money((select(2, TP.Everybody()))))
end
