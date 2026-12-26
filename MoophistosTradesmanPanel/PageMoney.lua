-- The page Gold, and a button in the game's own mailbox. The page Mail is in PageMail.lua.

local _, TP = ...

local UI = TP.UI
local max = math.max
local format = string.format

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

  gold.piggy = UI.Label(right, "GameFontHighlightSmall", 14, -334, 266)
  gold.pig = UI.Progress(right, 14, -350, 266)

  local over = CreateFrame("Frame", nil, right)

  over:SetPoint("TOPLEFT", 8, -330)
  over:SetWidth(278)
  over:SetHeight(36)
  over:EnableMouse(true)
  UI.Tip(over, "Piggy Bank", "Ebonhold's achievement for gold in the Warband bank. It gives you more ashes for good: 2% for 100,000 gold, 3% for 1,000,000 and 5% for 10,000,000.")

  for index, one in ipairs({
    { "deposit", "Put it away by itself when a bank opens" },
    { "fill", "And fill up when there is less" },
    { "shut", "Then close the bank again" },
    { "anywhere", "Toolbelt's bank: also after collecting mail" },
  }) do
    gold.ticks[one[1]] = UI.Tick(right, 14, -222 - (index - 1) * 24, 240, one[2], function(on)
      TP.opt[one[1]] = on
      TP.Turn()
    end)
  end
end

-- Ebonhold's achievement for gold in the Warband bank: how much, and the bonus on ashes
local PIGGY = { { 100000, 2 }, { 1000000, 3 }, { 10000000, 5 } }

local function RefreshPiggy(bank)
  local have, goal = math.floor((bank.gold or 0) / 10000), nil

  for _, one in ipairs(PIGGY) do
    goal = goal or have < one[1] and one or nil
  end

  gold.piggy:SetText(goal and format("Piggy Bank: %s of %s gold", bank.seen and TP.Number(have) or "?", TP.Number(goal[1])) or UI.GREEN .. "Piggy Bank: all three done|r")
  gold.pig:SetValue(goal and have / goal[1] or 1)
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
  RefreshPiggy(bank)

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
      take = { gold.right, 8, -182, 278, 32 }, ticks = { gold.right, 8, -216, 278, 102 } }
  end,
  news = function() return TP.NearCap() and UI.ORANGE .. "full|r" or "" end,
})

TP.Lines.mail = function()
  local box = TP.Mailbox()
  local count = box and box.ready + box.behind or 0

  return TP.NearCap() and UI.ORANGE .. "Almost full|r" or count > 0 and UI.GREEN .. TP.Plural(count, "mail") .. "|r" or not box and HasNewMail() and UI.GREEN .. "New mail|r" or format("%s in all",
    TP.Money((select(2, TP.Everybody()))))
end
