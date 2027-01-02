-- The first page: what's worth doing right now, and the Toolbelt. And the settings.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local home = {}

-- tells how a click has ended, if it has gone wrong
local function Told(ok, why)
  if not ok then
    TP.Tell(why, true)
  end
end

-- the things in the bags that are junk without a doubt, and what a vendor pays for them
function TP.Junk()
  local list, worth = {}, 0

  for _, item in ipairs(TP.Suggest()) do
    if item.what == "vendor" and item.tick and item.quality == 0 then
      list[#list + 1] = item
      worth = worth + item.value
    end
  end

  return list, worth
end

-- after collecting mail
function TP.MailDone(done, why)
  TP.Tell(why or TP.MailSummary(done), why)

  -- a mailbox that has to be opened once more comes before the bank
  if not why then
    TP.BankAfterMail()
  end
end

local function CollectMail()
  Told(TP.MailFromHere(TP.MailDone))
end

local function SellJunk()
  Told(TP.SellFromHere((TP.Junk()), function(count, copper)
    TP.Tell(format("Sold %s for %s.", TP.Plural(count, "thing"), TP.Money(copper)))
  end))
end

-- the DP market at the top of the first page
local function BuildTrade(page)
  local box = UI.Box(page, 0, 0, TP.WIDE, 62, 1)

  home.trade = box
  UI.Picture(UI.Icon(box, 9, -7, 48), "*Coin")
  home.head = UI.Label(box, "GameFontNormalLarge", 68, -11, 360)
  home.head:SetHeight(18)
  home.words = UI.Label(box, "GameFontHighlightSmall", 68, -33, 360)
  home.words:SetHeight(24)
  home.words:SetJustifyV("TOP")
  home.alarm = MooSkin.Fill(box:CreateTexture(nil, "ARTWORK"), "bad")
  home.alarm:SetPoint("TOPLEFT", 0, -8)
  home.alarm:SetPoint("BOTTOMLEFT", 0, 8)
  home.alarm:SetWidth(3)
  home.sell = UI.Quiet(UI.Push(box, "", 436, -20, 104, TP.SellDP))
  home.get = UI.Golden(UI.Push(box, "", 548, -17, 118, function()
    if TP.OrdersWaiting() > 0 then
      TP.GoOrders()
    else
      TP.ShowTrades("sellers")
      TP.Go("market")
    end
  end))
  home.get:SetHeight(28)
end

local LINES = 6

-- What's worth doing now, what brings most gold first: { icon, title, note, copper that comes in, text of the button, what it does, far: where to go
-- when it can't be done from here }
local PLACES = { mail = "at any mailbox", bank = "at any bank", vendor = "at any vendor", auction = "at any auctioneer" }

local function Jobs()
  local list = {}

  local function Add(icon, title, note, copper, text, run, part, at)
    -- a page instead of a function: the button only leads there
    local page = type(run) == "string" and run or nil

    list[#list + 1] = { icon = icon, title = title, note = note, copper = copper or 0, text = text, page = page, place = #list,
      run = page and function() TP.Go(page) end or run,
      far = part and not at() and not TP.Owns(part) and PLACES[part] or nil }
  end

  local count, worth, best, top, unknown = TP.SellNews()

  -- a newcomer: without prices this panel can't tell what anything is worth
  if unknown > 0 and TP.AtAuction() and (TP.CheckBags() or TP.ScanSoon()) then
    Add("INV_Misc_Spyglass_03", "Finding out what your things are worth", "That takes a moment, and you don't have to do anything.")
    list[1].first, list[1].busy, list[1].far = true, true, format("%d to go", unknown)
  elseif unknown > 0 and not TP.ScannedAt() and TP.CountPrices() < 100 then
    Add("INV_Misc_Spyglass_03", "Find out what your things are worth", "Open the auction house once. I look up the prices by myself.", 0,
      "Auction house", function() TP[TP.AtAuction() and "Go" or "OpenAuction"]("sell") end, "auction", TP.AtAuction)
    list[1].first = true
  end

  local box = TP.Mailbox()

  if box and box.todo > 0 then
    Add("INV_Letter_15", format("Collect %s", TP.Plural(box.ready + box.behind, "mail")), box.things > 0 and format("With %s in there.",
      TP.Plural(box.things, "item")) or "The gold from your sales.", box.gold, "Collect all mail", CollectMail, "mail", TP.AtMail)
  elseif not box and HasNewMail() then
    Add("INV_Letter_15", "You have new mail", "Gold and items, all in one go.", 0, "Collect all mail", CollectMail, "mail", TP.AtMail)
  end

  if count > 0 then
    Add("INV_Misc_Coin_02", format("Sell %s from your bags", TP.Plural(count, "thing")), format("The best one is %s, for %s.", best, TP.Coins(top)),
      worth, "Sell", "sell")
  end

  local junk, sum = TP.Junk()

  if #junk > 0 then
    Add("INV_Misc_Bag_08", format("Sell %s to a vendor", TP.Plural(#junk, "gray thing")), "Nobody buys these at the auction house.", sum,
      "Sell junk", SellJunk, "vendor", TP.AtVendor)
  end

  local need, cost = 0, 0

  for _, item in ipairs((TP.QuestItems())) do
    if item.contract and item.missing > 0 then
      need, cost = need + item.missing, cost + (item.price and item.price.low or 0) * item.missing
    end
  end

  if need > 0 then
    Add("INV_Misc_Note_02", format("Get %s for your contracts", TP.Plural(need, "thing")), cost > 0 and format("About %s at the auction house.",
      TP.Coins(cost)) or "What the call board wants from you.", 0, "Get them", "quests")
  end

  local crafts, words = TP.ReadyCrafts(), {}

  for _, one in ipairs(crafts) do
    words[#words + 1] = one.name
  end

  if crafts[1] then
    Add("Trade_Alchemy", format("%s ready again", TP.Plural(#crafts, "craft is", "crafts are")), table.concat(words, ", ") .. ". You have the materials.", 0, "Look at it", function()
      TP.ShowCooldowns()
      TP.Go("crafts")
    end)
  end

  local missing, sale, low = TP.WishNews()

  if sale > 0 then
    Add("INV_Misc_Book_09", format("%d of your %d missing tomes are for sale", sale, missing), format("From %s.", TP.Coins(low)), 0, "Look at them", "tomes")
  end

  local _, new, cheap, anvil, mine, least, work = TP.AffixNews()

  if mine > 0 then
    Add("Trade_BlackSmithing", format("%s for sale", TP.Plural(mine, "V affix for your build is", "V affixes for your build are")), format("From %s%s to put it on your own gear.", TP.Coins(least), work and format(", and %s at the anvil",
      TP.Coins(work)) or ", and the anvil's price"), 0, "Look at them", TP.ShowBuildAffixes)
  elseif (new or 0) > 0 then
    Add("Trade_BlackSmithing", format("%s for sale that you don't know yet", TP.Plural(new, "V affix", "V affixes")), format("From %s%s to put it on your own "
      .. "gear.", TP.Coins(cheap), anvil and format(", and %s at the anvil", TP.Coins(anvil)) or ", and the anvil's price"), 0, "Look at them", "affixes")
  end

  local yours = TP.Peers("you", "")

  if yours[1] then
    local post = yours[1]
    local name, quality = TP.PeerName(post)

    Add("INV_Misc_GroupLooking", format("%s %s %s", post.who, post.want and "wants" or "sells", TP.Colored(name, quality)), format("%s%s", post.gold > 0 and format("For %s gold. ", TP.Number(post.gold)) or
      "", #yours > 1 and format("%s more for you on the player market.", TP.Number(#yours - 1)) or post.want and "You have it. No auction house, no fee." or "It's on your list. No auction house, no fee."),
      post.want and post.gold * 10000 or 0, "Look at it", function()
        TP.ShowPeers("you")
        TP.Go("peers")
      end)
  end

  local more = TP.Surplus()

  if more >= 2 * TP.LITTLE and TP.HasWarband() and TP.Warband().open ~= false then
    Add("*PiggyIcon", format("Put %s into the Piggy Bank", TP.Coins(more)), format("All your characters share it. %s stays with you.",
      TP.Coins(TP.Keep())), 0, "Put gold away", function() Told(TP.BankFromHere()) end, "bank", TP.AtBank)
  end

  table.sort(list, function(one, two)
    if one.first ~= two.first then
      return one.first or false
    elseif one.copper ~= two.copper then
      return one.copper > two.copper
    end

    return one.place < two.place
  end)

  return list
end

-- What this panel can do, for somebody who is new: { walkthrough, icon, title, note, not when there's a job on this page }. These fill the page up as
-- long as there's room, three at the most, and each one goes away when its walkthrough is done, or with the cross next to it.
local HINTS = {
  { "sell", "INV_Misc_Coin_02", "Sell something", "You see what each thing brings, and one click puts it up.", "sell" },
  { "tome", "INV_Misc_Book_09", "Get an Echo tome for less", "A lasso waits for your price and rings. One click, and it's yours.", "tomes" },
  { "affix", "Trade_BlackSmithing", "Find a V affix", "What each one does, and the cheapest thing that has it on it.", "affixes" },
  { "vees", "Trade_Engraving", "Sell your V affixes", "One click offers all that you know to everybody with this panel." },
  { "quest", "INV_Misc_Note_02", "Get items for your contracts", "One lasso for everything that the call board wants.", "quests" },
  { "dpbuy", "*Coin", "Get things from the shop for gold", "Somebody with Donation Points buys them for you." },
  { "peers", "INV_Misc_GroupLooking", "Get a rare tome from a player", "Ask everybody with this panel for it, without the auction house." },
  { "service", "INV_Misc_GroupLooking", "Offer or book a service", "Runs, Torment unlocks and crafting for gold." },
}

local function Hints(jobs)
  local list, room, has = {}, LINES - #jobs, {}

  for _, job in ipairs(jobs) do
    has[job.page or ""] = true
  end

  for _, one in ipairs(HINTS) do
    if not TP.opt.walked[one[1]] and not has[one[5]] and #list < math.min(room, 3) then
      list[#list + 1] = { hint = one[1], icon = one[2], title = one[3], note = one[4], copper = 0, text = "Show me how", run = function() TP.Walk(one[1]) end }
    end
  end

  return list
end

local function BuildHome(page)
  BuildTrade(page)

  local now = UI.Box(page, 0, -70, TP.WIDE, 248)

  home.now = now
  UI.Label(now, "GameFontNormal", 12, -9, 300):SetText("Worth doing now")
  home.lines = {}

  for index = 1, LINES do
    local line = CreateFrame("Frame", nil, now)

    line:SetPoint("TOPLEFT", 1, -29 - (index - 1) * 36)
    line:SetWidth(TP.WIDE - 2)
    line:SetHeight(36)

    line.hair = UI.Under(line)
    line.icon = UI.Icon(line, 11, -5, 26)
    line.title = UI.Label(line, "GameFontHighlight", 47, -5, 330)
    line.note = UI.Label(line, "GameFontHighlightSmall", 47, -20, 330)
    line.title:SetHeight(14)
    line.note:SetHeight(12)
    line.sum = UI.Label(line, "GameFontNormalLarge", 376, -10, 140, "RIGHT")
    line.go = UI.Quiet(UI.Push(line, "", 532, -7, 132, function() line.job.run() end))
    line.far = UI.Label(line, "GameFontHighlightSmall", 532, -13, 132, "CENTER")

    -- the cross for what is only a hint
    line.off = CreateFrame("Button", nil, line, "UIPanelCloseButton")
    line.off:SetPoint("TOPLEFT", 642, -6)
    line.off:SetWidth(24)
    line.off:SetHeight(24)
    line.off:SetScript("OnClick", function()
      TP.opt.walked[line.job.hint] = true
      TP.Changed()
    end)
    UI.Tip(line.off, "I know that already")
    home.lines[index] = line
  end

  home.done = UI.Label(now, "GameFontHighlight", 120, -110, TP.WIDE - 240, "CENTER")
  home.done:SetText("Everything is done. Moo.")

  -- the Toolbelt as a row of pictures with their names: yours are bright and open with a click, the others can be had for gold
  local belt = UI.Box(page, 0, -326, TP.WIDE, 46)

  home.belt = belt
  UI.Label(belt, "GameFontNormal", 12, -17, 70):SetText("Toolbelt")
  home.parts = {}

  for index, part in ipairs(TP.BELT) do
    local button = CreateFrame("Button", nil, belt)

    button:SetPoint("TOPLEFT", 80 + (index - 1) * 66, -3)
    button:SetWidth(65)
    button:SetHeight(40)

    MooSkin.Fill(MooSkin.Soft(button, "HIGHLIGHT", 5), "veil")

    local square = CreateFrame("Frame", nil, button)

    square:SetPoint("TOP", 0, -1)
    square:SetWidth(26)
    square:SetHeight(26)
    UI.Edge(square, 0.6)
    button.icon = UI.Icon(square, 0, 0, 26)
    UI.Picture(button.icon, part[3])

    -- a small plus at the corner: this one can still be had
    button.plus = CreateFrame("Frame", nil, square)
    button.plus:SetPoint("BOTTOMRIGHT", 5, -2)
    button.plus:SetWidth(13)
    button.plus:SetHeight(13)
    MooSkin.Fill(MooSkin.Soft(button.plus, nil, 4), "high")
    UI.Art(button.plus, "Plus", 2, -2, 9, 9, "OVERLAY", "ink")
    button.word = UI.Label(button, "GameFontHighlightSmall", 0, -29, 65, "CENTER")
    button:SetScript("OnClick", function()
      if TP.Owns(part[1]) == false then
        TP.RequestGood(part[6])
      elseif part[4] then
        Told(TP.OpenPart(part[1]))
      end
    end)
    UI.Tip(button, part[2], function()
      return part[5] .. (TP.Owns(part[1]) == false and "\n\nNot yours yet. A click asks the DP market for it: somebody with Donation Points buys it for "
        .. "you, for gold." or part[4] and "\n\nYours. A click opens it." or "\n\nYours.")
    end)
    home.parts[index] = button
  end
end

local function RefreshTrade()
  local waiting, sellers, low, buyers = TP.TradeNews()
  local first = waiting > 0 and TP.Orders()[1]

  home.first = first
  UI.Show(home.alarm, first)
  home.head:SetText(first and "|cffffffff" .. (waiting > 1 and format("%d orders wait for you", waiting) or "An order waits for you") .. "|r"
    or sellers > 0 and format("%s DP, from %s per DP", sellers == 1 and "1 player sells" or sellers .. " players sell", TP.Coins(low * 10000))
    or "Shop items for gold")
  home.words:SetText(first and format("%s %s: %s. %s", first.with, first.role == "sell" and "wants to order" or "gets you", TP.NameGoods(first.items, 2),
    TP.DPGold(first.gold)) or "Get things from Ebonhold's shop for gold, or sell your Donation Points." .. (buyers > 0 and format(" %s right "
    .. "now.", buyers == 1 and "1 player looks for something" or buyers .. " players look for something") or ""))
  home.get:SetText(first and "My orders" or "Get shop items")
  home.sell:SetText(TP.MyTrade("dp") and "Change my DP" or "Sell my DP")
end

local function RefreshHome()
  -- so that the first page can say who sells DP right now
  TP.Channel.Want()
  RefreshTrade()

  local jobs = Jobs()
  local real, main = #jobs - (jobs[1] and jobs[1].busy and 1 or 0), nil

  for _, hint in ipairs(Hints(jobs)) do
    jobs[#jobs + 1] = hint
  end

  for index, line in ipairs(home.lines) do
    local job = jobs[index]

    line.job = job
    UI.Show(line, job)

    if job then
      local first = not main and not job.far and not job.hint

      main = main or first
      UI.Show(line.hair, jobs[index + 1] and index < LINES)
      UI.Picture(line.icon, job.icon)
      line.title:SetText(job.title)
      -- where there's no sum the words have its room, too
      line.title:SetWidth(job.copper > 0 and 330 or 476)
      line.note:SetWidth(job.copper > 0 and 330 or 476)
      line.note:SetText(UI.GREY .. job.note .. "|r")
      line.sum:SetText(job.copper > 0 and "+" .. TP.Money(job.copper) or "")
      UI.Show(line.go, not job.far)
      UI.Show(line.far, job.far)
      line.far:SetText(UI.GREY .. (job.far or "") .. "|r")
      line.go:SetText(job.text)
      line.go:SetWidth(job.hint and 104 or 132)
      UI.Show(line.off, job.hint)
      -- only one golden button: an order that waits for an answer comes before everything else
      UI.Look(line.go, first and not home.first and "main" or "quiet")
    end
  end

  UI.Look(home.get, (home.first or not main) and "main" or "quiet")

  UI.Show(home.done, #jobs == 0)

  for index, part in ipairs(TP.BELT) do
    local missing = TP.Owns(part[1]) == false

    home.parts[index].icon:SetAlpha(missing and 0.35 or 1)
    home.parts[index].word:SetText((missing and UI.GREY or "|cffffffff") .. part[7] .. "|r")
    UI.Show(home.parts[index].plus, missing)
  end

  home.jobs = real
end

TP.Lines.home = function()
  return home.jobs and (home.jobs > 0 and format("%s to do", TP.Plural(home.jobs, "thing")) or "Nothing to do") or "What to do now"
end

TP.Page({
  name = "home", title = "Home",
  about = "What's worth doing right now, and your Toolbelt.",
  icon = "INV_Misc_Map_01", place = 1,
  build = BuildHome,
  refresh = RefreshHome,
  parts = function() return { trade = home.trade, belt = home.belt, now = home.now } end,
})

-- Settings

local set = { ticks = {} }

local TICKS = {
  { "This panel" },
  { "house", "Open the auction house whenever I open this panel" },
  { "tips", "Show prices, tomes and drops in tooltips" },
  { "why", "Show what's protected and why, or that nothing needs it" },
  { "where", "Show where you have more of it, on all characters" },
  { "soldshare", "Tell what I've sold in 48 hours, see what others got" },
  { "Vendor" },
  { "yours", "Protect what came by mail or from a vendor" },
  { "grey", "Sell gray items whenever a vendor opens" },
  { "offernew", "Ask about worthless loot", 12, 150 },
  { "offermuch", "Ask about far too much of one thing", 178, 190 },
  { "dustask", "Small window when there's something to disenchant" },
  { "junk", "Tomes that I know, when an auction isn't worth it" },
  { "spare", "But keep those that another character could learn" },
  { "returns", "Things from expired auctions, as soon as they come back" },
  { "Player market" },
  { "peernews", "Tell me when somebody wants what I have, or sells what I want" },
  { "peerask", "Offer a request there when I lasso a tome" },
  { "offline", "Also show players who are offline, on all lists" },
  { "Mail" },
  { "pending", "Throw away the auction house's notes about pending sales" },
  { "post", "The page Mail in place of the game's mail window" },
  { "mailout", "In a small window of its own, not in the panel" },
}

local STEP = 16                         -- all of them have to fit into the box, so two short ones share a row: { option, words, x, width }

-- a tick for one option
local function Tick(box, x, y, width, name, words)
  set.ticks[name] = UI.Tick(box, x, y, width, words, function(on)
    if name == "light" then
      TP.SetLight(on)
    else
      TP.opt[name] = on
    end

    if name == "button" then
      TP.SetButton(on)
    elseif name == "cow" then
      TP.SetSky(on)
    elseif name == "face" then
      TP.SetFace(on)
    elseif name == "yours" then
      TP.GuardYours()
    end

    TP.Turn()
  end)
end

local function BuildSettings(page)
  local left = UI.Box(page, 0, 0, 372, TP.HIGH)
  local y = -8

  for _, one in ipairs(TICKS) do
    if one[2] then
      Tick(left, one[3] or 12, y, one[4] or 330, one[1], one[2])
      y = y - ((one[3] or 0) == 12 and 0 or STEP)
    else
      y = y - (y < -8 and 4 or 0)
      UI.Label(left, "GameFontNormalSmall", 14, y - 2, 320):SetText(one[1])
      y = y - 13
    end
  end

  UI.Tip(set.ticks.offline, "Players who are offline", "Their offers and requests stay on the lists for three days after they've gone. They're gray, and you can leave them a message that "
    .. "goes out by itself as soon as they're back.")
  UI.Tip(set.ticks.dustask, "Something to disenchant", "After a fight a small window asks for a click that disenchants the next thing of your auto-sell list. Without the tick it never comes, and what waits is on the page Auto-sell list.")
  UI.Tip(set.ticks.offernew, "Worthless loot", "When you loot something that no vendor pays for, or when it comes back from an expired auction, a small window offers to delete it. Once for each thing, and nothing goes without your click.")
  UI.Tip(set.ticks.offermuch, "Far too much of one thing", function()
    return format("The same window offers to sell or delete the rest when you have more than %d full stacks of one thing, over your bags and all banks. /mtp excess opens it, and you can change the number there.", TP.opt.muchstacks)
  end)
  UI.Tip(set.ticks.returns, "Expired auctions to a vendor", "What nobody wanted at the auction house is sold to a vendor as soon as it's out of your mailbox: with the Toolbelt's one right away, otherwise at the next one. What you keep and what others pay a lot for stays, unless you say so: /mtp expired opens the window for that.")
  UI.Tip(set.ticks.why, "Protected, and why", "For your own things the tooltip says who needs them: a contract from the call board, something that's made out of it, a recipe of yours, a quest or your build. And when nothing does, it says that, "
    .. "too, and whether a vendor gets it by itself.")
  UI.Tip(set.ticks.yours, "From your mail, or bought", "What you take out of your mail, buy from a vendor, buy back or get in a trade is protected: no vendor gets it by itself. An alt-click on it in your bag lets it go, and when the last one is "
    .. "gone, so is the protection. What you sell with a click of your own isn't meant.")
  UI.Tip(set.ticks.house, "The auction house comes along", "With the Toolbelt's auction house from Ebonhold's shop. Who doesn't have that one gets the panel by itself.")

  local right = UI.Box(page, 382, 0, 294, TP.HIGH)

  UI.Label(right, "GameFontNormalSmall", 14, -12, 150):SetText("How it looks")
  UI.Tip(UI.Quiet(UI.Push(right, "For all characters", 174, -7, 112, function() TP.ShowSame() end)), "For all characters", "What you set up counts for every character, at the auction house and everywhere else. Here you choose what this one has for itself, or that all of them take over what it has.")
  Tick(right, 12, -32, 90, "light", "Light windows")
  Tick(right, 136, -32, 122, "cow", "Picture in the background")
  Tick(right, 12, -50, 158, "face", "Moophisto on top of the window")
  Tick(right, 196, -50, 64, "button", "Minimap button")
  UI.Tip(set.ticks.light, "Light windows", function()
    return TP.LookIsSet() and "Bull Necessities by Moophisto decides that for all of Moophisto's windows. Its settings have the same tick." or "Dark words on a light ground, for all windows of this panel. /mtp light and /mtp dark do the same."
  end)
  set.words = UI.Slider(right, 14, -74, 264, "Size of the words", 90, 130, 10, UI.WordSize, TP.TextSize)
  UI.Tip(set.words, "Size of the words", function()
    return select(2, TP.LookIsSet()) and "Bull Necessities by Moophisto decides that for all of Moophisto's windows. Its settings have the same choice."
      or "Larger words where there's room for them. To make everything larger, pull at the lower right corner of the window."
  end)

  UI.Label(right, "GameFontHighlightSmall", 14, -116, 184):SetText("A character keeps this much gold")
  set.keep = UI.Count(right, 218, -112, 62, 6, function(text) TP.opt.keep = tonumber(text) or 0 end)
  UI.Tip(set.keep, "Gold that stays on a character", "Moo's Piggy Bank has a box for each character's own sum.")
  UI.Label(right, "GameFontHighlightSmall", 14, -140, 184):SetText("A known tome is worth an auction from")
  set.tomes = UI.Count(right, 218, -136, 62, 5, function(text)
    TP.opt.tomes = tonumber(text) or 0
    TP.Turn()
  end)
  UI.Tip(set.tomes, "Tomes that you know", "So much gold, after the auction house's fee.")

  UI.Label(right, "GameFontNormalSmall", 14, -168, 260):SetText("Auction house")
  Tick(right, 12, -181, 240, "first", "At an auctioneer, show this panel first")
  UI.Tip(set.ticks.first, "This panel first", "Without the tick the game's own page is the first one, and this panel is on the tabs next to it.")
  Tick(right, 12, -199, 240, "scan", "Scan it by itself when many prices are missing")
  UI.Tip(set.ticks.scan, "Scan by itself", "Only the quick scan of some seconds, and only after Scan all has worked once with one click. When your "
    .. "game closes during a scan, this turns itself off.")
  Tick(right, 12, -217, 240, "byamount", "As many in one auction as a contract asks for")
  UI.Tip(set.ticks.byamount, "As many as a contract asks for", "Whoever buys something for a profession contract of the call board wants exactly that many. So cloth, ore, potions and the like go up for sale by those amounts, as soon as "
    .. "the board or your quest log has shown them once. A size that you type in yourself goes first.")
  UI.Label(right, "GameFontNormalSmall", 14, -244, 260):SetText("Things that you wanted to keep")
  set.kept = UI.Label(right, "GameFontHighlightSmall", 14, -259, 266)
  set.again = UI.Quiet(UI.Push(right, "Suggest them again", 14, -276, 130, function()
    for id in pairs(TP.lists.choice) do
      TP.lists.choice[id] = nil
    end

    wipe(TP.lists.noask)

    TP.Turn()
  end))
  set.asks = UI.Quiet(UI.Push(right, "", 150, -276, 130, function()
    TradesmanPanelDB.unasked = nil
    TP.Tell("I ask you everything again.")
  end))
  UI.Tip(set.asks, "Bring the questions back", "All of those that you've ticked off with \"Never ask this again\".")
  UI.Line(right, 14, -307, 266)
  set.about = MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 14, -314, 266), "soft")
end

local function RefreshSettings()
  for name, tick in pairs(set.ticks) do
    tick:SetChecked(TP.opt[name])
  end

  local kept, free = TP.Choices()

  set.kept:SetText((kept == 0 and "None. A right-click in My bags keeps something." or TP.Plural(kept, "thing") .. ".") .. (free > 0 and format(" You've let go of %d.", free) or ""))
  UI.Enable(set.again, kept + free > 0)

  local off = 0

  for _ in pairs(UI.Unasked()) do
    off = off + 1
  end

  set.asks:SetText(off > 0 and format("Ask again (%d)", off) or "Ask again")
  UI.Enable(set.asks, off > 0)
  local light, words = TP.LookIsSet()

  UI.Rest(set.ticks.light, light)
  UI.Rest(set.words, words)
  set.ticks.light:SetChecked(MooSkin.Mode() == "light")
  set.words:Refresh()
  set.about:SetText(format("Version %s. Prices for %s, %s. The auction house keeps %d%% of a sale%s.", TP.VERSION, TP.Plural(TP.CountPrices(), "item"), TP.opt.soldshare and "and what you sell goes to other panels, never who bought it" or "all of them only on your computer", TP.Cut() * 100 + 0.5, TP.realm.cut and ", that's from your own sales" or ""))
end

TP.Page({
  name = "settings", title = "Settings",
  about = "What the panel does by itself, and how it looks.",
  icon = "Trade_Engineering", place = 11,
  build = BuildSettings,
  refresh = RefreshSettings,
  show = function()
    set.keep:SetText(tostring(TP.opt.keep))
    set.tomes:SetText(tostring(TP.opt.tomes))
  end,
})
