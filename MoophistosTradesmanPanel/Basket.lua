-- Everything that your contracts still want, with one click. This looks at the auction house by itself, picks the cheapest auctions up to your Max prices, and one click buys all of them. The click has to
-- be yours: the game takes no purchase from an addon alone, but as many as you like in the moment of a click. So everything has to be ready before that. When the game gives out the whole auction house at
-- once, which it does every 15 minutes, all of it is on one list, and then one click is enough. In between it goes from page to page, with a click for each, and the button stays where it is.
-- Only what a contract asks for is bought, never what one could make it from.
--
-- The page Professions uses the same for the steps of its queue (craft = true). There it first looks at everything whose price decides between making and buying, see Plan.lua, and then gets what the steps want.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local ceil, max, min = math.ceil, math.max, math.min
local format = string.format

local KEEP = 90                         -- seconds that the whole auction house stays in the game's memory for your click
local MANY = 40                         -- purchases with one click
local TRIES = 2                         -- so often it looks for something, when somebody else was faster
local STRANGE = 500 * 10000             -- so much copper at the most for a thing that nobody knows a price of
local AGAIN, TALK = 20, 180             -- seconds until the auction house is there again after a trip to the bank: with the Toolbelt, and when you have to open it yourself
local SHOWN = 7                         -- lines in the small window
local WIDE = 372

local Basket = {}

TP.Basket = Basket

-- What's going on: { state = "look", "page", "ready", "gold", "back" or "buying", whole = all of it is on one list, loads = { { rows, name, page }, ... } a click for each, at = the one that it's at,
-- line = names that it still looks for, seen, all = how many it has looked for, tries = name -> times, bought, pieces, paid, til = until when it waits for your click, loud = the small window shows it }
local run
local refused = false                   -- "Not now", until the auction house opens the next time
local last                              -- { words, bad, at }: how the last one has ended
local popup

local function Set(state)
  if run then
    run.state, run.til = state, state == "ready" and GetTime() + KEEP or nil
  end

  TP.Changed()
end

-- What's missing: { { item, name, left, most }, ... }. most: nil when nobody knows a price.
local function Wants(craft)
  if craft == nil and run and run.parts then
    return run.parts.wants()
  elseif craft or craft == nil and run and run.craft then
    return TP.PlanWants()
  end

  local list = {}

  for _, item in ipairs((TP.QuestItems(true))) do
    if item.contract and item.missing > 0 then
      list[#list + 1] = { item = item, name = item.name, left = item.missing, most = TP.WareMost(item) }
    end
  end

  return list
end

-- So many pieces, the cheapest first. A bigger stack is fine, as long as all of it costs no more than the pieces that are still missing may, or as long as everything together stays within the Max price for all of
-- them. Returns the auctions and how many pieces that is.
local function Take(fits, target, most)
  local list, count, paid = {}, 0, 0

  for _, row in ipairs(fits) do
    local left = target - count

    if left > 0 and (row.buyout <= most * min(row.count, left) or paid + row.buyout <= most * target) then
      list[#list + 1], count, paid = row, count + row.count, paid + row.buyout
    end
  end

  return list, count
end

-- the auctions to buy for one of them
local function Pick(want, rows)
  local fits, there, low, most = {}, 0, nil, want.most

  for _, row in ipairs(rows) do
    if row.name == want.name and not row.mine and row.buyout > 0 then
      low = min(low or row.unit, row.unit)
    end
  end

  -- without a price of its own the cheapest one says what it's worth, but not for a fortune
  if not most and low and low * want.left <= STRANGE then
    most = low * 1.2
  end

  for _, row in ipairs(most and rows or {}) do
    if row.name == want.name and not row.mine and row.buyout > 0 and row.unit <= most then
      fits[#fits + 1], there = row, there + row.count
    end
  end

  table.sort(fits, function(a, b)
    if a.unit ~= b.unit then
      return a.unit < b.unit
    end

    return a.count < b.count
  end)

  if not want.item or not TP.opt.wholeonly then
    return (Take(fits, want.left, most or 0))
  end

  -- for a contract only whole turn-ins count: when it isn't enough for this many, perhaps it is for one less
  while there > 0 do
    local target = min(want.left, (TP.WholeTurns(want.item, there)))
    local list, count = Take(fits, target, most)

    if count >= target then
      return list
    end

    there = count
  end

  return {}
end

local function Sum(rows)
  local copper, pieces = 0, 0

  for _, row in ipairs(rows) do
    copper, pieces = copper + row.buyout, pieces + row.count
  end

  return copper, pieces
end

-- all auctions that it's about, in all loads that are still to come
local function Rows()
  local list = {}

  for index = run and run.at or 1, run and #run.loads or 0 do
    for _, row in ipairs(run.loads[index].rows) do
      list[#list + 1] = row
    end
  end

  return list
end

-- the same thing by thing: { { name, key, count, auctions, copper }, ... }
local function Lines()
  local list, by = {}, {}

  for _, row in ipairs(Rows()) do
    local one = by[row.name]

    if not one then
      one = { name = row.name, key = row.key, texture = row.texture, quality = row.quality, count = 0, auctions = 0, copper = 0 }
      by[row.name], list[#list + 1] = one, one
    end

    one.count, one.auctions, one.copper = one.count + row.count, one.auctions + 1, one.copper + row.buyout
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list
end

-- the long list goes out of the game's memory
local function Drop()
  if run and run.whole then
    run.whole = false
    TP.Hold(false)
    TP.DropWhole()
  else
    TP.Hold(false)
  end
end

local function End(words, bad)
  local was = run

  Drop()
  run = nil

  if popup then
    popup:Hide()
  end

  if words then
    last = { words = words, bad = bad, at = GetTime() }
    TP.Tell(words, bad)

    if was and was.bought > 0 then
      TP.Say("%s", words)
    end
  end

  TP.Turn()
end

-- how it has ended, in words
local function Finish()
  local still = 0

  for _, want in ipairs(Wants()) do
    still = still + 1
  end

  if run.parts then
    run.parts.finished()
  end

  if run.craft then
    return End(run.bought == 0 and "Nobody sells what's missing for a fair price right now." or format("Bought %s for %s. They come by mail.%s", TP.Plural(run.bought, "auction"), TP.Money(run.paid), still > 0 and
      format(" %s still missing.", still == 1 and "One thing is" or still .. " things are") or ""), run.bought == 0)
  elseif run.bought == 0 then
    return End(still > 0 and "Nothing is for sale up to your Max prices right now. A lasso waits for it." or "Your contracts have everything they want.", still > 0)
  end

  End(format("Bought %s for %s, %s. They come by mail.%s", TP.Plural(run.bought, "auction"), TP.Money(run.paid), TP.Plural(run.pieces, "piece"), still > 0 and format(" %s still missing something: there's nothing more up to "
    .. "your Max prices.", still == 1 and "One thing is" or still .. " things are") or " That's everything your contracts want."))
end

local Next, Page

-- the auctions for one of them, each page with a click of its own
local function Load(this, want, rows)
  local loads, order = {}, {}

  for _, row in ipairs(Pick(want, rows)) do
    local id = format("%s/%d", row.asked or want.name, row.page or 0)

    if not loads[id] then
      loads[id] = { rows = {}, name = row.asked or want.name, page = row.page or 0 }
      order[#order + 1] = loads[id]
    end

    table.insert(loads[id].rows, row)
  end

  for _, load in ipairs(order) do
    this.loads[#this.loads + 1] = load
  end
end

-- For the queue: everything has been looked at, so the prices are fresh, and the steps are what they are. Returns whether one of them wants something that nobody has looked at yet.
local function Decide(this)
  for _, want in ipairs(Wants()) do
    if not this.found[want.name] then
      this.line[#this.line + 1], this.all = want.name, this.all + 1
    end
  end

  if this.line[1] then
    return true
  end

  for _, want in ipairs(Wants()) do
    Load(this, want, this.found[want.name])
  end

  this.found = {}

  return false
end

-- one thing after the other, when the game doesn't give out everything at once
local function Look()
  local this = run
  local name = table.remove(this.line, 1)

  if not name and this.craft and Decide(this) then
    name = table.remove(this.line, 1)
  end

  if not name then
    this.at = 1

    return Next()
  end

  Set("look")
  this.seen = this.seen + 1
  this.tries[name] = (this.tries[name] or 0) + 1
  TP.FindAuctions(name, nil, function(rows, why)
    if this ~= run then
      return
    elseif why then
      return End(why, true)
    end

    if this.craft then
      this.found[name] = rows
    end

    -- now there may be a price for it, and a lasso or another click can have bought some of it
    for _, want in ipairs(this.craft and {} or Wants()) do
      if want.name == name then
        Load(this, want, rows)
      end
    end

    TP.After(0.05, function()
      if this == run then
        Look()
      end
    end)
  end, nil, nil, true)
end

-- the next one, up to the click
function Next()
  local load = run.loads[run.at]

  if load and #load.rows == 0 then
    run.at = run.at + 1

    return Next()
  elseif not load then
    local rest = {}

    -- what somebody else was faster with is looked for once more
    for _, want in ipairs(Wants()) do
      if run.lost[want.name] and (run.tries[want.name] or 0) < TRIES then
        rest[#rest + 1] = want.name
      end
    end

    if #rest == 0 then
      return Finish()
    end

    Drop()
    run.line, run.loads, run.at, run.seen, run.all, run.lost = rest, {}, 1, 0, #rest, {}

    return Look()
  end

  if run.whole then
    TP.Hold(true)

    return Set("ready")
  end

  Page()
end

-- is this auction one of those?
local function Alike(row, other)
  return row.key == other.key and row.count == other.count and row.buyout == other.buyout and not other.mine
end

-- the page with the auctions of this load. It has to be the one that the game shows when you click.
function Page()
  local this, load = run, run.loads[run.at]

  Set("page")
  TP.Search({
    name = load.name, page = load.page, only = true, hot = true,
    onPage = function(_, rows)
      local taken, list = {}, {}

      for _, row in ipairs(load.rows) do
        for index, other in ipairs(rows) do
          if not taken[index] and Alike(row, other) then
            taken[index], other.asked, other.page = true, load.name, load.page
            list[#list + 1] = other
            break
          end
        end
      end

      if #list < #load.rows then
        this.lost[load.rows[1].name] = true
      end

      load.fresh = list
    end,
    onDone = function(_, why)
      if this ~= run then
        return
      elseif why then
        return End(why, true)
      end

      load.rows = load.fresh or {}

      if #load.rows == 0 then
        this.at = this.at + 1

        return Next()
      end

      TP.Hold(true)
      Set("ready")
    end,
  })
end

-- Gold out of the bank, when there isn't enough on hand. That closes the auction house for a moment, so afterwards it goes from page to page.
local function Fetch(copper)
  local this, all = run, Sum(Rows())

  Drop()
  Set("gold")
  TP.Draw(copper, all, function(ok, why, wait)
    if this ~= run then
      return
    elseif not ok and wait then
      return TP.After(wait, function()
        if this == run then
          Fetch(copper)
        end
      end)
    elseif not ok then
      return End(why or "The gold didn't come.", true)
    end

    Set("back")
    TP.Wait(TP.Owns("auction") and AGAIN or TALK, function()
      if this ~= run or TP.AtAuction() then
        return true
      end
    end, function(there)
      if this ~= run then
        return
      elseif not there then
        return End("The gold is in your bags, but the auction house didn't open again. Open it, and click once more.", true)
      end

      local names = {}

      for _, want in ipairs(Wants()) do
        names[#names + 1] = want.name
      end

      this.line, this.loads, this.at, this.seen, this.all, this.tries = names, {}, 1, 0, #names, {}
      Look()
    end)
  end)
end

-- Your click. Only straight from a button!
local function Buy()
  local this, load = run, run.loads[run.at]
  local rows, sum, money = {}, 0, GetMoney()

  for _, row in ipairs(load.rows) do
    if #rows < (TP.realm.single and 1 or MANY) and sum + row.buyout <= money then
      rows[#rows + 1], sum = row, sum + row.buyout
    end
  end

  if #rows == 0 then
    local need = load.rows[1].buyout

    if not TP.CanPay(need) then
      return End(TP.Short(need), true)
    end

    return Fetch(need)
  end

  local count = TP.BuyMany(rows, function(bought, lost, late)
    if this ~= run then
      return
    end

    local done, copper = {}, 0

    for _, row in ipairs(bought) do
      local ware = TP.me.wares[row.name]

      done[row] = true
      this.bought, this.pieces, this.paid, copper = this.bought + 1, this.pieces + row.count, this.paid + row.buyout, copper + row.buyout

      if ware and not ware.craft then
        ware.got, ware.paid = ware.got + row.count, (ware.paid or 0) + row.buyout
        TP.me.wares[row.name] = ware.got < ware.want and ware or nil
      end
    end

    for _, row in ipairs(lost) do
      done[row], this.lost[row.name] = true, true
    end

    if copper > 0 then
      PlaySound("LOOTWINDOWCOINSOUND")
      TP.Cheer(format("Bought %s for %s!", TP.Plural(#bought, "auction"), TP.Coins(copper)))
    end

    if late then
      -- perhaps it's yours, perhaps not. A second one would be worse than none.
      return End("The server didn't say whether all of it has worked. Look into your mailbox before you buy more.", true)
    end

    local rest = {}

    for _, row in ipairs(load.rows) do
      if not done[row] then
        rest[#rest + 1] = row
      end
    end

    load.rows = rest

    if #rest == 0 then
      this.at = this.at + 1
      TP.Hold(false)

      return Next()
    elseif this.whole then
      return Set("ready")               -- there wasn't enough gold for all, or it has to be one click for each
    end

    Next()
  end)

  if count == 0 then
    -- another search has taken its place
    this.whole = false

    local names, seen = {}, {}

    for _, row in ipairs(Rows()) do
      if not seen[row.name] then
        seen[row.name], names[#names + 1] = true, row.name
      end
    end

    this.line, this.loads, this.at, this.seen, this.all, this.tries = names, {}, 1, 0, #names, {}
    TP.Hold(false)

    return Look()
  end

  Set("buying")
end

local function New(loud)
  last = nil
  run = { state = "look", loads = {}, at = 1, line = {}, seen = 0, all = 0, tries = {}, lost = {}, found = {}, bought = 0, pieces = 0, paid = 0, loud = loud }

  return run
end

-- Gets it all ready. quiet: nobody has asked for it, so it only does what takes a moment.
function Basket.Go(quiet)
  local wants = Wants()

  if run or not TP.AtAuction() or #wants == 0 or TP.Bidding() or TP.Posting() then
    return false
  elseif TP.ScanSoon() then
    return true                         -- a scan is going on, and it catches what's wanted
  elseif TP.CanScanWhole() and (TP.opt.scan or not quiet) then
    TP.ScanAll(function() end)
    TP.Changed()

    return true
  end

  local this = New(false)

  for _, want in ipairs(wants) do
    this.line[#this.line + 1] = want.name
  end

  this.all, this.quiet = #this.line, quiet
  Look()

  return true
end

-- The same for the queue: looks at what's missing and at what that could be made of, and gets ready what's cheaper. Returns false and why not. parts: for the window "Buy materials" instead, see PartsBuy.lua,
-- { wants = function, the same as TP.PlanWants, names = function, the same as TP.PlanNames, or nil, finished = runs when all of it has been looked for }
function Basket.Craft(parts)
  if run and run.craft and run.parts ~= parts then
    return false, "One moment, something else is just being bought."
  elseif run and run.craft and run.state == "ready" then
    Buy()
    return true
  elseif run and run.craft then
    return true
  elseif run or TP.Bidding() or TP.Posting() or TP.ScanSoon() then
    return false, "One moment, something else is going on at the auction house."
  elseif not TP.AtAuction() then
    TP.OpenAuction()
    return true
  end

  local names = not parts and TP.PlanNames() or parts and parts.names and parts.names() or {}
  local this = New(false)

  this.craft, this.parts, this.line = true, parts, names
  this.all = #names
  Look()

  return true
end

-- the click on the big button
function Basket.Click()
  if run and run.state == "ready" then
    return Buy()
  elseif run then
    return
  elseif not TP.AtAuction() then
    return TP.OpenAuction()
  end

  refused = false

  if not Basket.Go() then
    TP.Tell("Your contracts have everything they want.")
  end
end

function Basket.Stop()
  if run and run.state ~= "buying" then
    End(run.bought > 0 and format("Bought %s for %s. The rest stays where it is.", TP.Plural(run.bought, "auction"), TP.Money(run.paid)) or nil)
  end
end

-- the page with its button has gone. A trip to the bank closes it, too, and that goes on.
function Basket.Leave()
  if run and not run.loud and not run.parts and (run.state == "look" or run.state == "page" or run.state == "ready") then
    End()
  end
end

function Basket.Refuse()
  refused = true
  Basket.Stop()
end

-- the names that a scan of everything has to look for: name -> true, or nil
function Basket.Names()
  local names

  for _, want in ipairs(not run and Wants(false) or {}) do
    names = names or {}
    names[want.name] = true
  end

  return names
end

-- a scan has them. rows: all auctions with one of those names, each with its place on the long list
function Basket.Caught(rows)
  if run or TP.Bidding() then
    return
  end

  local load = { rows = {} }

  for _, want in ipairs(Wants()) do
    for _, row in ipairs(Pick(want, rows)) do
      table.insert(load.rows, row)
    end
  end

  if #load.rows == 0 then
    return
  end

  local this = New(TP.opt.questoffer and not refused and not TP.Shows("quests"))

  this.whole, this.loads[1] = true, load
  Next()
end

-- does the long list have to stay in the game's memory?
function Basket.Holds()
  return run and run.whole or false
end

function Basket.Busy()
  return run ~= nil
end

-- For the page and the small window: { state, lines, sum, auctions, step, steps = how many clicks, words = what stands on the button, can = it can be clicked, note }. craft: for the page Professions, which only
-- wants to know about its own, and gets nil when nothing of that is going on. parts: the same for "Buy materials".
function Basket.Now(craft, parts)
  local there = TP.AtAuction()

  if craft and not (run and run.craft and run.parts == parts) then
    return nil
  elseif not craft and run and run.craft then
    return { lines = {}, sum = 0, auctions = 0, words = "One moment...", can = false, note = "Something for your professions is just being bought." }
  end

  if not run then
    local wants = #Wants(false)
    local scans = there and TP.ScanSoon()
    local fresh = last and GetTime() - last.at < 12 and last or nil

    return { lines = {}, sum = 0, auctions = 0, words = scans and "Looking at everything..." or not there and TP.Owns("auction") and "Auction house" or "Buy all quest items",
      can = not scans and wants > 0 and (there or TP.Owns("auction")) or false, note = fresh and fresh.words or wants == 0 and "Your contracts have everything they want." or not there and not TP.Owns("auction")
      and "At any auctioneer." or "", bad = fresh and fresh.bad }
  end

  local rows = Rows()
  local load = run.loads[run.at]
  local sum = Sum(rows)
  local here, steps = Sum(load and load.rows or {}), max(0, #run.loads - run.at + 1)
  local now = { state = run.state, lines = Lines(), sum = sum, auctions = #rows, steps = steps, note = "" }

  if run.state == "ready" and steps > 1 then
    now.words, now.can = format("Buy %s for %s", load.rows[1].name, TP.Coins(here)), true
    now.note = format("%s in all, %s. The button stays here, just go on clicking.", TP.Coins(sum), TP.Plural(steps, "click"))
  elseif run.state == "ready" then
    now.words, now.can = format("Buy %s for %s", #rows == 1 and rows[1].name or format("all %d", #rows), TP.Coins(sum)), true
    now.note = GetMoney() < sum and TP.CanPay(sum) and "Missing gold comes out of the Piggy Bank." or GetMoney() < sum and TP.Short(sum) or run.whole and "One click buys all of it." or ""
  else
    now.words = run.state == "look" and format("Looking, %d of %d", run.seen, run.all) or run.state == "gold" and "Getting the gold..." or run.state == "back" and (TP.Owns("auction") and "One moment..."
      or "Talk to the auctioneer again") or run.state == "buying" and "Buying..." or "One moment..."
  end

  return now
end

-- The small window. It comes up when the auction house opens and there's something for your contracts.

local function Build()
  popup = UI.Popup("TradesmanPanelBasket", WIDE, 120, "For your contracts", "DIALOG", nil, true)
  popup.words = UI.Label(popup, "GameFontHighlightSmall", 20, -38, WIDE - 40)
  popup.lines = {}

  for index = 1, SHOWN do
    local line = CreateFrame("Frame", nil, popup)

    line:SetPoint("TOPLEFT", 20, -56 - (index - 1) * 19)
    line:SetWidth(WIDE - 40)
    line:SetHeight(18)
    line.icon = UI.Icon(line, 0, -1, 16)
    line.name = UI.Label(line, "GameFontHighlightSmall", 22, -3, WIDE - 160)
    line.name:SetHeight(12)
    line.copper = UI.Label(line, "GameFontHighlightSmall", WIDE - 140, -3, 100, "RIGHT")
    popup.lines[index] = line
  end

  popup.yes = UI.Golden(UI.Push(popup, "", 20, -60, 214, function()
    if run and run.state == "ready" then
      Buy()
    end
  end))
  popup.no = UI.Quiet(UI.Push(popup, "Not now", 242, -60, WIDE - 262, function() popup:Hide() end))
  popup.never = UI.Tick(popup, 20, -90, 300, "Offer this whenever the auction house opens", function(on) TP.opt.questoffer = on end)
  UI.Tip(popup.never, "Offer this", "The same is on the page Quest items at any time, with a Max price for each thing.")
  popup.note = UI.Label(popup, "GameFontHighlightSmall", 20, -90, WIDE - 40)
  popup:SetScript("OnHide", function()
    if run and run.loud then
      run.loud = false

      if run.state ~= "buying" then
        Basket.Refuse()
      end
    end
  end)
end

local function Draw()
  if not run or not run.loud then
    if popup and popup:IsShown() then
      popup:Hide()
    end

    return
  elseif not popup then
    Build()
  end

  local now = Basket.Now()
  local many = #now.lines
  local rows = min(many, SHOWN)
  local y = -56 - rows * 19 - 6

  popup.words:SetText(format("%s, up to your Max prices:", TP.Plural(now.auctions, "auction")))

  for index, line in ipairs(popup.lines) do
    local one = now.lines[index]

    UI.Show(line, one and index <= rows)

    if one then
      local more = index == SHOWN and many > SHOWN

      line.icon:SetTexture(more and "Interface\\Icons\\INV_Misc_Bag_08" or one.texture)
      line.name:SetText(more and format("and %d more things", many - SHOWN + 1) or format("%s x%d", TP.Colored(one.name, one.quality), one.count))
      line.copper:SetText(more and "" or TP.Exact(one.copper))
    end
  end

  popup.yes:ClearAllPoints()
  popup.yes:SetPoint("TOPLEFT", 20, y)
  popup.no:ClearAllPoints()
  popup.no:SetPoint("TOPLEFT", 242, y)
  popup.note:ClearAllPoints()
  popup.note:SetPoint("TOPLEFT", 20, y - 28)
  popup.note:SetText(UI.GREY .. now.note .. "|r")
  popup.never:ClearAllPoints()
  popup.never:SetPoint("TOPLEFT", 18, y - 42)
  popup.never:SetChecked(TP.opt.questoffer)
  popup.yes:SetText(now.words)
  UI.Enable(popup.yes, now.can)
  popup:SetHeight(-y + 72)
  popup:Show()
end

TP.OnStart(function()
  local function Watch()
    -- nobody has clicked: that long list is a lot of memory, and other searches want to go on
    if run and run.state == "ready" and run.til < GetTime() then
      End()
    end

    if run and run.loud or popup and popup:IsShown() then
      Draw()
    end

    TP.After(0.2, Watch)
  end

  Watch()
end)

TP.On("AUCTION_HOUSE_SHOW", function()
  refused = false
  TP.AskBoard()                         -- it says which quests are contracts, and what those want that you haven't taken yet
end)

TP.On("AUCTION_HOUSE_CLOSED", function()
  -- the trip to the bank closes it for a moment
  if run and run.state ~= "gold" and run.state ~= "back" then
    if run.whole then
      run.whole = false                 -- the game has thrown its list away already
    end

    End(run.bought > 0 and format("Bought %s for %s. They come by mail.", TP.Plural(run.bought, "auction"), TP.Money(run.paid)) or nil)
  end
end)
