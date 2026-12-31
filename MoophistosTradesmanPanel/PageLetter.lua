-- Writing a letter and reading one, on the page Mail in the place of its list. With these two nobody needs the game's own mail window any more.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local max, min = math.max, math.min
local find, format, lower, match, sub = string.find, string.format, string.lower, string.match, string.sub

local PLACES = ATTACHMENTS_MAX_SEND or 12
local TAKES = ATTACHMENTS_MAX_RECEIVE or 16
local ANSWER = 8                        -- seconds for the server to say that a letter is on its way
local NAMES = 5                         -- so many names are offered below the receiver
local SOON = 1.5                        -- seconds until the list has noticed that a letter is gone

local Letter = {}

TP.Letter = Letter

local mode                              -- "write", "read", or nil for the list
local form, sheet = {}, {}
local cod = false                       -- cash on delivery: the gold is what the receiver pays
local sending                           -- { to, words, at, since }
local reading                           -- the mail that's open: one of TP.Mails()

function Letter.Mode()
  return mode
end

-- Who one writes to: your own characters, your group, friends and the guild. { { name, what }, ... }
local function Names()
  local list, seen = {}, { [lower(TP.name)] = true }

  local function Add(name, what)
    name = name and match(name, "^[^%-]+")

    if name and name ~= "" and not seen[lower(name)] then
      seen[lower(name)] = true
      list[#list + 1] = { name, what }
    end
  end

  local own = {}

  for name in pairs(TP.realm.people) do
    own[#own + 1] = name
  end

  table.sort(own)

  for _, name in ipairs(own) do
    Add(name, "Your own character")
  end

  for index = 1, GetNumPartyMembers() do
    Add(UnitName("party" .. index), "In your group")
  end

  for index = 1, GetNumFriends() do
    Add(GetFriendInfo(index), "On your list of friends")
  end

  for index = 1, IsInGuild() and GetNumGuildMembers() or 0 do
    Add(GetGuildRosterInfo(index), "In your guild")
  end

  return list
end

-- those that begin with what's in the box
local function Offer(typed)
  local list = {}

  typed = lower(strtrim(typed))

  for _, one in ipairs(Names()) do
    if #list < NAMES and sub(lower(one[1]), 1, #typed) == typed and lower(one[1]) ~= typed then
      list[#list + 1] = one
    end
  end

  return list
end

-- what's in the letter so far: { { place, name, count, link, icon }, ... }
local function Things()
  local list = {}

  for place = 1, PLACES do
    local name, icon, count = GetSendMailItem(place)

    if name then
      list[#list + 1] = { place = place, name = name, icon = icon, count = count or 1, link = GetSendMailItemLink and GetSendMailItemLink(place) or nil }
    end
  end

  return list
end

-- is a letter being written right now, here or in the game's own window?
function Letter.Open()
  local other = _G.SendMailFrame

  return TP.AtMail() and (mode == "write" or other and other:IsVisible()) and true or false
end

local function Named(bag, slot)
  local link = GetContainerItemLink(bag, slot)

  return link and match(link, "%[(.-)%]")
end

-- One stack out of your bags into the letter. Returns false when there's no letter.
function Letter.Add(bag, slot)
  if not Letter.Open() or CursorHasItem() then
    return false
  end

  local link = GetContainerItemLink(bag, slot)

  if #Things() >= PLACES then
    TP.Tell(format("A letter only has room for %d things.", PLACES), true)
  elseif link and not select(3, GetContainerItemInfo(bag, slot)) then
    PickupContainerItem(bag, slot)
    ClickSendMailItemButton()

    -- soulbound, and the game has said so
    if CursorHasItem() then
      ClearCursor()
    end
  end

  TP.Changed()

  return true
end

-- Everything with the same name as what lies in that place of your bags goes into the letter, as many stacks as fit, and the one that was clicked comes first. false when there's no letter or nothing there.
function Letter.Fill(bag, slot)
  local name = Letter.Open() and Named(bag, slot)

  if not name or CursorHasItem() then
    return false
  end

  local before, there = {}, 0

  for _, thing in ipairs(Things()) do
    there = there + 1
    before[thing.place] = true
  end

  local left = 0

  local function Put(b, s)
    local _, count, locked = GetContainerItemInfo(b, s)

    if not count or locked then
      return
    elseif there >= PLACES then
      left = left + count
      return
    end

    -- without a number the game takes the first free place
    PickupContainerItem(b, s)
    ClickSendMailItemButton()

    -- soulbound: the game has said so, and it goes back
    if CursorHasItem() then
      ClearCursor()
    else
      there = there + 1
    end
  end

  Put(bag, slot)

  for b = 0, 4 do
    for s = 1, GetContainerNumSlots(b) do
      if (b ~= bag or s ~= slot) and Named(b, s) == name then
        Put(b, s)
      end
    end
  end

  local pieces = 0

  for _, thing in ipairs(Things()) do
    pieces = pieces + (before[thing.place] and 0 or thing.count)
  end

  if pieces > 0 or left > 0 then
    TP.Tell((pieces > 0 and format("In the letter: %s x%d. ", name, pieces) or "") .. (left > 0 and format("%d more stay in your bags, because a letter only has %d places.", left, PLACES) or ""), pieces == 0)
  end

  TP.Changed()

  return true
end

-- Ctrl or Alt and a click in the bags. Without a letter it does what it always does.
local click = _G.ContainerFrameItemButton_OnModifiedClick

if type(click) == "function" then
  _G.ContainerFrameItemButton_OnModifiedClick = function(self, ...)
    if (IsControlKeyDown() or IsAltKeyDown()) and self:GetParent() and Letter.Fill(self:GetParent():GetID(), self:GetID()) then
      return
    end

    return click(self, ...)
  end
end

-- and the tooltip of what's in the bags says so meanwhile
if GameTooltip.SetBagItem then
  hooksecurefunc(GameTooltip, "SetBagItem", function(self, bag)
    if Letter.Open() and bag and bag >= 0 and bag <= 4 then
      self:AddLine("Ctrl-click: all of these go into the letter", 0.5, 0.86, 0.55)
      self:Show()
    end
  end)
end

-- "Frostweave Cloth x20 and 2 more things"
local function Inside(things)
  local first = things[1]

  return first and first.name .. (first.count > 1 and " x" .. first.count or "") .. (#things > 1 and " and " .. TP.Plural(#things - 1, "more thing") or "")
end

local function Subject(things, copper)
  local typed = strtrim(form.subject:GetText())

  return typed ~= "" and typed or things[1] and sub(things[1].name .. (things[1].count > 1 and " (" .. things[1].count .. ")" or ""), 1, 64) or copper > 0 and "Gold" or
    strtrim(form.text:GetText()) ~= "" and "A letter" or ""
end

-- Why it can't go out yet, or nil. What there is to say about it stands at the bottom.
local function No()
  local to, things, copper = strtrim(form.to:GetText()), Things(), form.gold:Get()

  if sending then
    return "It's on its way..."
  elseif not TP.AtMail() then
    return "Go to a mailbox first."
  elseif to == "" then
    return "Who should get it?"
  elseif lower(to) == lower(TP.name) then
    return "You can't write to yourself."
  elseif cod and not things[1] then
    return "Cash on delivery needs something in the letter."
  elseif cod and copper == 0 then
    return "How much gold do you want for it?"
  elseif cod and copper > TP.COD then
    return "The game allows 10,000g at the most for cash on delivery."
  elseif not cod and copper + GetSendMailPrice() > GetMoney() then
    return "You don't have that much gold."
  elseif not things[1] and copper == 0 and strtrim(form.text:GetText()) == "" and strtrim(form.subject:GetText()) == "" then
    return "There's nothing in it yet."
  end
end

local function Done(ok, why)
  local job = sending

  sending = nil

  if not job then
    return
  elseif not ok then
    TP.Tell(format("The letter to %s didn't go out. %s", job.to, why or "Everything is still here."), true)
    return
  end

  TP.Tell(format("Sent to %s: %s.", job.to, job.words))
  -- the receiver stays: whoever sends things to another character of his has more of them
  form.subject:SetText("")
  form.text:Write("")
  form.gold:Set(0)
end

local function Go()
  local to, things, copper = strtrim(form.to:GetText()), Things(), form.gold:Get()
  local subject = Subject(things, copper)

  sending = { to = to, at = GetTime(), since = TP.Mark(), words = Inside(things) or copper > 0 and not cod and TP.Coins(copper) or "a letter" }

  if things[1] and copper > 0 then
    sending.words = sending.words .. (cod and " for " or " and ") .. TP.Coins(copper)
  end

  -- one of them always has to be nothing
  SetSendMailMoney(cod and 0 or copper)
  SetSendMailCOD(cod and copper or 0)

  if SelectStationery then
    pcall(SelectStationery, 1)
  end

  SendMail(to, subject, form.text:GetText())
  TP.Changed()
end

local function Send()
  local why, copper, things = No(), form.gold:Get(), Things()

  if why then
    return TP.Tell(why, true)
  elseif copper == 0 then
    return Go()
  end

  local to = strtrim(form.to:GetText())

  UI.Ask(cod and "Send it with cash on delivery?" or "Send this gold?", cod and format("%s gets %s and pays %s for it. What isn't paid comes back to you after three days.", to, Inside(things),
    TP.Exact(copper)) or format("%s for %s%s. Gold that's sent by mail only comes back when the other one sends it back.", TP.Exact(copper), to, things[1] and ", together with " .. Inside(things)
    or ""), "Send it", Go, nil, "letter")
end

for _, event in ipairs({ "MAIL_SEND_INFO_UPDATE", "MAIL_SEND_SUCCESS", "MAIL_FAILED" }) do
  TP.On(event, function()
    if sending and event == "MAIL_SEND_SUCCESS" then
      Done(true)
    elseif sending and event == "MAIL_FAILED" then
      Done(false, TP.Problem(sending.since, "ERR_MAIL_TARGET_NOT_FOUND", "ERR_MAIL_REACHED_CAP", "ERR_NOT_ENOUGH_MONEY", "ERR_MAIL_BOUND_ITEM", "ERR_MAIL_TO_SELF", "ERR_PLAYER_WRONG_FACTION"))
    end

    TP.Changed()
  end)
end

-- With this the game puts what you right-click in your bags into the letter
local function Bags(on)
  if SetSendMailShowing then
    SetSendMailShowing(on)
  end
end

-- to, subject: what's filled in already
function Letter.Write(to, subject)
  mode = "write"

  if to then
    form.to:SetText(to)
    form.subject:SetText(subject or "")
  end

  cod = false
  Bags(true)

  -- what goes in comes out of your bags: One bag, or the game's own ones for whoever has those
  if TP.opt.onebag then
    TP.ShowBags()
  elseif OpenAllBags then
    pcall(OpenAllBags, true)
  end

  if form.to:GetText() == "" then
    form.to:SetFocus()
  elseif to then
    form.text:SetFocus()
  end

  TP.Changed()
end

function Letter.Read(mail)
  mode, reading = "read", mail
  sheet.fresh = true
  Bags(false)
  TP.Changed()
end

function Letter.Close()
  if mode == "write" then
    Bags(false)

    -- what has been put in goes back into the bags
    if not sending and Things()[1] then
      ClearSendMail()
    end
  end

  mode, reading = nil, nil
  TP.BagsDone()
  UI.CloseQuestion("letter")
  TP.Changed()
end

-- the same mail in the new list: numbers change when others come or go
local function Again()
  local best

  for _, mail in ipairs(reading and TP.Mails() or {}) do
    if mail.name == reading.name and (not best or math.abs(mail.index - reading.index) < math.abs(best.index - reading.index)) then
      best = mail
    end
  end

  return best
end

local function Back(parent)
  return UI.Quiet(UI.Push(parent, "Back to my mail", TP.WIDE - 128, 0, 128, Letter.Close))
end

-- A square for something in a letter. click(place, which)
local function Slot(parent, x, y, place, click)
  local slot = UI.Square(parent, x, y, 36)

  slot.back = slot:CreateTexture(nil, "BACKGROUND")
  slot.back:SetTexture(0.03, 0.025, 0.035, 0.9)
  slot.back:SetAllPoints()
  slot.count = MooSize.Text(slot, "NumberFontNormalSmall")
  slot.count:SetPoint("BOTTOMRIGHT", -2, 2)
  slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  slot:SetScript("OnClick", function(self, which)
    if not UI.LinkItem(self.link) then
      click(place, which)
      TP.Changed()
    end
  end)

  function slot:Put(icon, count, link)
    self.icon:SetTexture(icon)
    self.count:SetText((count or 1) > 1 and count or "")
    self.link = link
  end

  return slot
end

local function BuildForm(page)
  local frame = CreateFrame("Frame", nil, page)

  form.frame = frame
  frame:SetPoint("TOPLEFT", 0, 0)
  frame:SetWidth(TP.WIDE)
  frame:SetHeight(TP.HIGH)
  UI.Label(frame, "GameFontNormalLarge", 6, -4, 300):SetText("A new letter")
  Back(frame)

  local left = UI.Box(frame, 0, -28, 412, 286)

  UI.Label(left, "GameFontNormalSmall", 12, -13, 60):SetText("To")
  form.to = UI.Input(left, 78, -8, 150, 12, "A name", function() end, function()
    -- enter takes the first one that's offered
    local first = Offer(form.to:GetText())[1]

    if first and strtrim(form.to:GetText()) ~= "" then
      form.to:SetText(first[1])
    end

    form.subject:SetFocus()
  end)
  form.to:SetScript("OnTabPressed", function() form.subject:SetFocus() end)
  form.names = {}

  for index = 1, NAMES do
    local name = UI.Flat(left, 74 + (index - 1) * 66, -32, 62, function(self)
      form.to:SetText(self.name)
      form.to:ClearFocus()
    end)

    UI.Tip(name, function() return name.name end, function() return name.what end)
    form.names[index] = name
  end

  UI.Label(left, "GameFontNormalSmall", 12, -59, 60):SetText("Subject")
  form.subject = UI.Input(left, 78, -54, 320, 64, "What it's about. Without it: what's in it.", function() end, function() form.text:SetFocus() end)
  form.subject:SetScript("OnTabPressed", function() form.text:SetFocus() end)
  form.text = UI.Note(left, 10, -80, 392, 196, 500, function() end)
  form.hint = UI.Label(form.text, "GameFontDisableSmall", 1, -1, 370)
  form.hint:SetText("Some words for it, if you like")

  local right = UI.Box(frame, 422, -28, 254, 286)

  UI.Label(right, "GameFontNormalSmall", 10, -10, 234):SetText("What goes with it")

  local hint = UI.Label(right, "GameFontHighlightSmall", 10, -25, 234)

  hint:SetText("Right-click things in your bags, or drop them here. Ctrl-click: everything with that name.")
  hint:SetTextColor(0.68, 0.64, 0.6)
  hint:SetHeight(24)
  form.slots = {}

  for place = 1, PLACES do
    local slot = Slot(right, 9 + (place - 1) % 6 * 40, -52 - math.floor((place - 1) / 6) * 40, place, function(at, which)
      ClickSendMailItemButton(at, which == "RightButton")
    end)

    slot:SetScript("OnReceiveDrag", function() ClickSendMailItemButton(place) end)
    form.slots[place] = slot
  end

  UI.Label(right, "GameFontNormalSmall", 10, -145, 60):SetText("Gold")
  form.gold = UI.MoneyBox(right, 50, -140, function() end)
  form.send = UI.Tick(right, 8, -168, 210, "Send this gold with it", function() cod = false end, true)
  form.ask = UI.Tick(right, 8, -188, 210, "Ask for it: cash on delivery", function() cod = true end, true)
  UI.Tip(form.ask, "Cash on delivery", "The receiver only gets the things when he pays this much. 10,000g at the most, and only with something in the letter.")
  form.price = UI.Label(right, "GameFontHighlightSmall", 10, -262, 234)
  form.price:SetTextColor(0.68, 0.64, 0.6)

  form.bar = UI.Bar(frame)
  form.go = UI.Big(UI.Push(form.bar, "Send it", TP.WIDE - 178, -8, 170, Send))
end

local function RefreshForm()
  local typed, offered, things, copper = strtrim(form.to:GetText()), Offer(form.to:GetText()), Things(), form.gold:Get()

  if sending and GetTime() - sending.at > ANSWER then
    Done(false, "The server didn't answer. Look into your bags before you send it again.")
  end

  for index, button in ipairs(form.names) do
    local one = offered[index]

    UI.Show(button, one)

    if one then
      button.name, button.what = one[1], one[2]
      button:Paint(one[1])
    end
  end

  for place, slot in ipairs(form.slots) do
    local name, icon, count = GetSendMailItem(place)

    slot:Put(name and icon or nil, count, name and GetSendMailItemLink and GetSendMailItemLink(place) or nil)
  end

  if cod and not things[1] then
    cod = false
  end

  UI.Show(form.hint, form.text:GetText() == "" and not form.text:HasFocus())
  form.send:SetChecked(not cod)
  form.ask:SetChecked(cod)
  UI.Enable(form.ask, things[1])
  form.price:SetText("Postage: " .. TP.Coins(GetSendMailPrice()))

  local why = No()

  form.bar:Write(typed == "" and "A letter" or format("To %s: %s", typed, Inside(things) or copper > 0 and not cod and "gold" or "a letter"), why or cod and "You get the gold when it's paid." or
    "Items take an hour to someone else, and are there at once for your own characters.", copper > 0 and TP.Money(copper) or "", "Interface\\Icons\\INV_Letter_17")
  form.bar.get:SetText(cod and "You ask for" or "You send")
  UI.Enable(form.go, not why)
end

local function BuildSheet(page)
  local frame = CreateFrame("Frame", nil, page)

  sheet.frame = frame
  frame:SetPoint("TOPLEFT", 0, 0)
  frame:SetWidth(TP.WIDE)
  frame:SetHeight(TP.HIGH)
  sheet.title = UI.Label(frame, "GameFontNormalLarge", 6, -4, TP.WIDE - 150)
  sheet.title:SetHeight(16)
  Back(frame)

  local left = UI.Box(frame, 0, -28, 412, 286)

  sheet.from = UI.Label(left, "GameFontHighlightSmall", 12, -10, 388)
  sheet.from:SetHeight(12)
  sheet.text = UI.Note(left, 10, -28, 392, 248, 8000, function() sheet.text:Write(sheet.words or "") end, true)

  sheet.instead = UI.Label(sheet.text, "GameFontHighlightSmall", 1, -1, 370)
  sheet.instead:SetTextColor(0.8, 0.76, 0.72)

  local view = sheet.text:GetParent()

  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", function(self, turn)
    self:SetVerticalScroll(max(0, min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - turn * 24)))
  end)

  local right = UI.Box(frame, 422, -28, 254, 286)

  sheet.what = UI.Label(right, "GameFontNormalSmall", 10, -10, 234)
  sheet.slots = {}

  for place = 1, TAKES do
    sheet.slots[place] = Slot(right, 9 + (place - 1) % 6 * 40, -28 - math.floor((place - 1) / 6) * 40, place, function(at)
      local mail = Again()

      if mail and mail.cod > 0 then
        TP.Tell("This one wants money. The button at the bottom pays for it.", true)
      elseif mail and GetInboxItem(mail.index, at) then
        TakeInboxItem(mail.index, at)
      end
    end)
  end

  sheet.answer = UI.Quiet(UI.Push(right, "Answer", 10, -160, 234, function()
    local mail = Again() or reading
    local subject = mail.subject

    Letter.Write(mail.sender, sub(find(subject, "^RE:") and subject or "RE: " .. subject, 1, 64))
  end))
  sheet.back = UI.Quiet(UI.Push(right, "Send it back", 10, -186, 234, function()
    local mail = Again()

    if mail then
      UI.Ask("Send this back?", format("Everything in it goes back to %s.", mail.sender), "Send it back", function()
        local now = Again()

        if now and now.name == mail.name then
          ReturnInboxItem(now.index)
          Letter.Close()
        end
      end, nil, "letter")
    end
  end))
  sheet.drop = UI.Quiet(UI.Push(right, "Throw it away", 10, -212, 234, function()
    local mail = Again()

    if mail then
      UI.Ask("Throw this letter away?", "What's written in it is gone for good. There's nothing else in it any more.", "Throw it away", function()
        local now = Again()

        if now and now.name == mail.name and now.money == 0 and now.items == 0 then
          DeleteInboxItem(now.index)
          Letter.Close()
        end
      end, nil, "letter")
    end
  end))
  sheet.bar = UI.Bar(frame)
  sheet.go = UI.Big(UI.Push(sheet.bar, "", TP.WIDE - 178, -8, 170, function()
    local mail = Again()

    if mail then
      TP.TakeMail(mail)
    end
  end))
end

-- What's written in it. A mail from the auction house has no words, only numbers.
local function Written(mail)
  local words = GetInboxText(mail.index)

  if words and strtrim(words) ~= "" then
    return words
  end

  local kind, name, who, bid, buyout, deposit, share = GetInboxInvoiceInfo(mail.index)
  local price = max(bid or 0, 0)

  if not kind or not name then
    return "", "Nothing is written in it."
  elseif kind == "buyer" then
    return "", format("%s%s, for %s.", name, who and " from " .. who or "", TP.Coins(price))
  end

  return "", format("%s%s, for %s.\n\nDeposit that you get back: %s\nWhat the auction house keeps: %s%s", name, who and " to " .. who or "", TP.Coins(price > 0 and price or buyout or 0),
    TP.Coins(deposit or 0), TP.Coins(share or 0), kind == "seller_temp_invoice" and "\n\nThe gold comes with another mail, about an hour after the sale." or "")
end

local function RefreshSheet()
  local mail = Again()

  -- it's gone: taken out, sent back, or somebody has walked away
  if not mail then
    sheet.gone = sheet.gone or GetTime()

    if not TP.AtMail() or GetTime() - sheet.gone > SOON then
      sheet.gone = nil
      Letter.Close()
    end

    return
  end

  sheet.gone, reading = nil, mail

  local words, instead = Written(mail)
  local full = mail.money > 0 or mail.items > 0

  sheet.title:SetText(mail.subject ~= "" and mail.subject or "A letter")
  sheet.from:SetText(format("From %s%s|r   %s", UI.GOLD or "|cffffd100", mail.sender, mail.days > 0 and UI.GREY .. format("still here for %s", mail.days >= 1 and TP.Plural(math.floor(
    mail.days), "day") or "less than a day") .. "|r" or ""))

  sheet.instead:SetText(instead or "")

  if sheet.fresh or words ~= sheet.words then
    sheet.fresh, sheet.words = nil, words
    sheet.text:Write(words)
    sheet.text:GetParent():SetVerticalScroll(0)
  end

  sheet.what:SetText(mail.items > 0 and "What's in it: click to take it out" or mail.money > 0 and "Only gold is in it" or "There's nothing else in it")

  for place, slot in ipairs(sheet.slots) do
    local name, icon, count = GetInboxItem(mail.index, place)

    UI.Show(slot, name)
    slot:Put(icon, count, name and GetInboxItemLink(mail.index, place) or nil)
  end

  local player = mail.kind == "others" or mail.kind == "cod"

  UI.Show(sheet.answer, player and not mail.gm)
  UI.Show(sheet.back, player and not InboxItemCanDelete(mail.index))
  UI.Show(sheet.drop, not full and InboxItemCanDelete(mail.index))

  local inside = {}

  if mail.money > 0 then
    inside[1] = TP.Coins(mail.money)
  end

  if mail.items > 0 then
    inside[#inside + 1] = TP.Plural(mail.items, "item")
  end

  sheet.bar:Write(mail.cod > 0 and "It wants money" or inside[1] and table.concat(inside, " and ") or "Only a letter", mail.cod > 0 and "Pay it, and what's in it is yours." or
    inside[1] and "One click puts all of it into your bags." or "You can answer it, or throw it away.", mail.cod > 0 and TP.Money(mail.cod) or mail.money > 0 and TP.Money(mail.money) or "",
    "Interface\\Icons\\INV_Letter_15")
  sheet.bar.get:SetText(mail.cod > 0 and "You pay" or "You get")
  sheet.go:SetText(mail.cod > 0 and "Pay and take it" or "Take it out")
  UI.Enable(sheet.go, full and not TP.Mailing() and (mail.cod == 0 or GetMoney() >= mail.cod))
end

function Letter.Build(page)
  BuildForm(page)
  BuildSheet(page)
end

-- Returns whether one of the two is there instead of the list
function Letter.Refresh()
  if mode and not TP.AtMail() then
    Letter.Close()
  end

  UI.Show(form.frame, mode == "write")
  UI.Show(sheet.frame, mode == "read")

  if mode == "write" then
    RefreshForm()
  elseif mode == "read" then
    RefreshSheet()
  end

  return mode ~= nil
end

-- when the page isn't there any more: the game may go on using things with a right-click
function Letter.Hide()
  if mode == "write" then
    Bags(false)
  end
end

function Letter.Show()
  if mode == "write" then
    Bags(true)
  end
end
