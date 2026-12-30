-- What has to be said before anybody trades DP: the terms, with the post of the GMs, each time that somebody puts something on the DP
-- market, orders or says yes. And what to do when it goes wrong anyway: a ticket for the GMs with everything in it that both panels have
-- written down.
-- The GMs act when somebody has been scammed: he takes the gold or the items and doesn't do his part. Just backing out of an agreed trade isn't punished
-- (a GM's answer to Moophisto, December 30, 2026), so nothing in here may say that it is.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

-- "Fraudulent trades will be treated as theft", from the GMs, in #announcements on September 17, 2026
TP.RULES = "https://discord.com/channels/1429854156444794884/1441055036976398397/1550050406661492797"

local TICKET = 1900                     -- letters that fit into a ticket of Ebonhold
local STOCK = 500                       -- and into the game's own one

-- Links and texts to take along

local copy

-- a box with a text to copy, when the client can't do it by itself
local function ShowCopy(title, text)
  if not copy then
    copy = UI.Popup("TradesmanPanelCopy", 460, 120, "", "FULLSCREEN_DIALOG")
    copy.word = UI.Label(copy, "GameFontHighlightSmall", 20, -40, 420)
    copy.word:SetText("Press Ctrl+C to copy it, then paste it into your browser.")
    copy.box = UI.Input(copy, 26, -66, 410, 2000, nil, function(now)
      if now ~= copy.text then
        copy.box:SetText(copy.text)
        copy.box:HighlightText()
      end
    end)
  end

  copy.word:SetText("Press Ctrl+C to copy it, then paste it into your browser.")
  copy.text = text
  copy.title:SetText(title)
  copy:Show()
  copy.box:SetText(text)
  copy.box:SetFocus()
  copy.box:HighlightText()
end

-- puts a text into the clipboard, or into a box to copy it from
function TP.Copy(text, title)
  if type(CopyToClipboard) == "function" and pcall(CopyToClipboard, text) then
    TP.Tell("Copied. Paste it with Ctrl+V.")
  else
    ShowCopy(title, text)
    copy.word:SetText("Press Ctrl+C to copy it, then paste it where you want it.")
  end
end

-- opens a link in the browser
function TP.OpenLink(url, title)
  local open = EbonholdOpenURL

  if type(open) == "function" and pcall(open, url) then
    TP.Tell("Opened in your browser.")
  else
    ShowCopy(title or "Open this in your browser", url)
  end
end

-- The terms

local terms
local HIGH = 432                        -- without a warning

local TEXT = "|cffffd1001.|r Prices are public. The rules want the exact price for things from the shop in the world chat first, and nobody may "
  .. "haggle about it in whispers. So this panel says it there for you, and an order always goes by a price that was public.\n\n|cffffd1002.|r Until something has changed hands, both of you can still back out, and that isn't "
  .. "against any rule. What isn't allowed is a scam: taking the gold or the items and then not doing your part of the trade.\n\n|cffffd1003.|r The shop doesn't take anything back. The seller only buys after "
  .. "both have said yes, and even then the buyer could still back out. So look at the reviews first.\n\n|cffffd1004.|r The GMs ask you to document what you agree on. This panel writes it down for both of you, and it goes out "
  .. "as a whisper, so it's in the server's log, too.\n\n|cffffd1005.|r If somebody scams you, the button Report makes a ticket for the "
  .. "GMs out of it. Afterwards you can review each other. Reviews count for all characters of a player, so others see which ones are yours."

local function BuildTerms()
  terms = UI.Popup("TradesmanPanelTerms", 540, HIGH, "")
  UI.Rim(terms)                         -- all small windows of the DP market have the golden frame
  terms.icon = UI.Icon(terms, 24, -52, 44)
  terms.icon:SetTexture("Interface\\Icons\\INV_Scroll_06")
  UI.Label(terms, "GameFontNormalLarge", 82, -56, 430):SetText("Terms for trading DP")
  terms.what = UI.Label(terms, "GameFontHighlight", 82, -78, 440)
  terms.what:SetHeight(28)
  terms.what:SetJustifyV("TOP")
  UI.Label(terms, "GameFontHighlightSmall", 24, -114, 492):SetText(TEXT)
  UI.Quiet(UI.Push(terms, "The rule about prices", 24, -326, 158, function() TP.OpenLink(TP.PUBLIC, "The GMs' rule about prices") end))
  UI.Quiet(UI.Push(terms, "The GMs' post about theft", 188, -326, 176, function() TP.OpenLink(TP.RULES, "The GMs' post about trades") end))
  UI.Label(terms, "GameFontDisableSmall", 376, -331, 150):SetText("On the Ebonhold Discord")
  terms.line = UI.Label(terms, "GameFontHighlightSmall", 24, -356, 492)
  terms.line:SetHeight(40)
  terms.line:SetJustifyV("TOP")
  terms.warn = UI.Label(terms, "GameFontHighlightSmall", 24, -356, 492)

  -- the lower part goes along with the lower edge, because a warning takes some room above it
  local low = CreateFrame("Frame", nil, terms)

  low:SetPoint("BOTTOMLEFT")
  low:SetWidth(540)
  low:SetHeight(78)
  terms.agree = UI.Tick(low, 22, -4, 300, "I agree to these terms", function(on) UI.Enable(terms.go, on) end)
  terms.go = UI.Golden(UI.Push(low, "", 24, -38, 240, function()
    terms:Hide()
    TP.KinAgreed()
    terms.run()
  end))
  UI.Quiet(UI.Push(low, "Cancel", 276, -38, 110, function() terms:Hide() end))
  terms.face = UI.Face(terms, 260, 110, "HIGH")
  terms:SetScript("OnShow", function() TP.FaceIsOn(terms, true) end)
  terms:SetScript("OnHide", function() TP.FaceIsOn(terms, false) end)
end

-- what: what you're about to do. yes: the text on the button. run: does it. worries: what to know before that, a list of sentences. line: what goes into the world chat with that click
function TP.Terms(what, yes, run, worries, line)
  if not terms then
    BuildTerms()
  end

  terms.run = run
  terms.what:SetText(what)
  terms.go:SetText(yes)
  terms.warn:SetText(worries and #worries > 0 and UI.ORANGE .. table.concat(worries, "\n") .. "|r" or "")
  terms.line:SetText(line and format("%sThis goes into the world chat:|r %s", UI.GOLD, line) or "")

  local more = line and 46 or 0

  terms.warn:ClearAllPoints()
  terms.warn:SetPoint("TOPLEFT", 24, -356 - more)
  terms:SetHeight(HIGH + more + (worries and #worries > 0 and #worries * 14 + 6 or 0))
  terms.agree:SetChecked(false)
  UI.Enable(terms.go, false)
  terms:Show()
end

function TP.CloseTerms()
  if terms then
    terms:Hide()
  end
end

-- A ticket

local report

-- what a scam looks like, for the one who buys and the one who sells
local REASONS = {
  buy = { "They took the gold and kept the items.", "They gave me less than we agreed on.", "I've paid, and now they want more gold.",
    "I've paid, and they don't answer any more." },
  sell = { "They took the items and didn't pay.", "They paid less than we agreed on.", "They have the items and want a lower price.",
    "They have the items and don't answer." },
}

-- the ticket for an order: what went wrong in your own words, and what both panels have written down
function TP.TicketText(order, reason)
  return format("A trade of DP shop items for gold went wrong. I'm %s, the other player is %s.\n%s\n\n%s\n\nWritten down by Moophisto's "
    .. "Tradesman Panel. The order and the answer also went out as whispers, so they're in your log.", TP.name, order.with, reason,
    TP.OrderText(order))
end

local function Write()
  local reason = REASONS[report.order.role][report.reason]

  report.note:Write(TP.TicketText(report.order, reason))
  report.reasons:Refresh()
end

local function CanSend()
  local own = ProjectEbonhold and ProjectEbonhold.CustomTicket and ProjectEbonhold.CustomTicket.Submit

  return type(own) == "function" and own or nil
end

local function Send()
  local order, text = report.order, report.note:GetText()
  local own = CanSend()

  if own then
    TP.Safe(own, string.sub(text, 1, TICKET))
  elseif type(NewGMTicket) == "function" then
    NewGMTicket(string.sub(text, 1, STOCK), true)
  else
    return TP.Tell("Your client has no way to send a ticket from here. Copy the text and use /ticket.", true)
  end

  order.reported = time()
  order.log[#order.log + 1] = { time(), format("%s has sent a ticket to the GMs.", TP.name) }
  report:Hide()
  TP.Tell("The ticket is on its way. The answer comes in the chat.")
end

local function BuildReport()
  report = UI.Popup("TradesmanPanelReport", 560, 424, "Ticket for the GMs")
  report:ClearAllPoints()
  report:SetPoint("CENTER", 0, -14)     -- below Moophisto's chin
  UI.Rim(report)
  report.what = UI.Label(report, "GameFontHighlightSmall", 20, -40, 510)
  report.ticks = {}

  for index = 1, 4 do
    report.ticks[index] = UI.Tick(report, 20 + (index - 1) % 2 * 262, -62 - math.floor((index - 1) / 2) * 20, 236, "", function()
      report.reason = index
      Write()
    end, true)
  end

  report.reasons = { Refresh = function()
    for index, tick in ipairs(report.ticks) do
      tick:SetChecked(report.reason == index)
      tick.label:SetText(REASONS[report.order.role][index])
    end
  end }
  UI.Label(report, "GameFontNormalSmall", 20, -110, 510):SetText("The ticket. You can change it, but stay with what has really happened.")
  report.note = UI.Note(report, 18, -128, 524, 196, TICKET, function() end, true)
  report.hint = UI.Label(report, "GameFontDisableSmall", 20, -332, 520)
  report.send = UI.Push(report, "Send it to the GMs", 18, -382, 190, Send)
  local copying = UI.Push(report, "Copy the text", 218, -382, 130, function()
    local text = report.note:GetText()

    if type(CopyToClipboard) == "function" and pcall(CopyToClipboard, text) then
      TP.Tell("Copied. You can paste it with Ctrl+V.")
    else
      report.note:SetFocus()
      report.note:HighlightText()
      TP.Tell("Press Ctrl+C to copy it.")
    end
  end)
  UI.Quiet(copying)
  UI.Quiet(UI.Push(report, "Cancel", 358, -382, 110, function() report:Hide() end))
end

-- whether something has changed hands, as far as one of the two panels knows
local function Moved(order)
  local claim = order.claim or {}

  for _, items in ipairs({ order.got or {}, claim.items or {} }) do
    for _, count in pairs(items) do
      if (tonumber(count) or 0) > 0 then
        return true
      end
    end
  end

  return (order.paid or 0) > 0 or (tonumber(claim.paid) or 0) > 0
end

-- opens the ticket for an order that has gone wrong
function TP.Report(order)
  if not report then
    BuildReport()
  end

  report.order, report.reason = order, 1
  report.what:SetText(format("%s, %s gold, with %s. What went wrong?", TP.NameGoods(order.items, 3, true), TP.Number(order.gold), order.with))
  report.hint:SetText(Moved(order) and "Try to sort it out with a whisper first. A ticket that you have open gets replaced by this one, and the GMs punish it when somebody sends tickets again and again."
    or UI.ORANGE .. "As far as this panel knows, nothing has changed hands yet, and just backing out isn't against any rule. So only send this when they've got something from you.|r")
  report:Show()
  Write()
end
