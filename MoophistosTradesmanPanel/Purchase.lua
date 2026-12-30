-- The window in which everything is bought. The game takes a purchase only in the very moment of a click, never from an addon alone. So
-- this gets everything ready first, the gold and the right page of the auction house, and then one click on the button is enough. A lasso
-- shows its catch in here, too, and rings.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local WIDTH, HEIGHT = 420, 172
local CHIN = 26                         -- Moophisto's chin needs some room when he sits on it
local MORE = 28                         -- and a lasso has a second row of buttons
local SAFE, SOON = 0.7, 0.25            -- seconds until the button works, so that nobody buys by accident. The first one is for a lasso.
local LOOK = 12                         -- seconds until it looks again whether the auction is still there
local RING, RINGS = 7, 3                -- seconds from one ring to the next, and how many there are
local AGAIN, TALK = 20, 180             -- seconds until the auction house is there again: with the Toolbelt, and when you have to open it yourself
local TRIPS = 2                         -- so often it goes to the bank for one purchase

local window
local deal                              -- what the window is about, see TP.Purchase
local resting = false                   -- it stays open without a deal, because the next one comes in a moment

-- it's over. ok: bought. why: what went wrong. It's nil when you didn't want it, and empty when there's nothing to say about it.
local function End(this, ok, why, late)
  if this ~= deal then
    return
  end

  deal = nil
  resting = ok and this.stay or false
  TP.Hold(false)

  if not resting then
    window:Hide()
  end

  TP.Safe(this.done, ok, why, late, this.row)
  TP.Changed()
end

-- something new shows up: a moment without a button that works
local function New(this, first)
  this.from = GetTime() + (first and this.loud and SAFE or SOON)
end

local Ready

-- the cheapest auction of an item, looked up right now
local function Find(this)
  this.state = "looking"
  TP.FindAuctions(this.name, this.key, function(rows, why)
    if this ~= deal then
      return
    end

    for _, row in ipairs(rows) do
      if not row.mine and this.was and row.buyout > this.was * 1.2 then
        return End(this, false, format("Somebody else was faster. The cheapest one costs %s now.", TP.Money(row.buyout)))
      elseif not row.mine then
        this.row = row
        New(this)
        return Ready(this)
      end
    end

    End(this, false, why or "Nobody sells one right now.")
  end, nil, nil, true)
end

-- The bank has pushed the auction house off the screen. As soon as that's there again, it goes on where it was, up to the click. With the
-- Toolbelt it opens by itself.
local function Return(this)
  if this.state == "back" then
    return
  elseif TP.AtAuction() then
    return Ready(this)
  end

  this.state = "back"
  TP.Wait(TP.Owns("auction") and AGAIN or TALK, function()
    if this ~= deal or TP.AtAuction() then
      return true
    end
  end, function(there)
    if this ~= deal then
      return
    elseif there then
      this.state = "page"
      Ready(this)
    else
      End(this, false, "The gold is in your bags, but the auction house didn't open again. Open it, and buy it there.")
    end
  end)
end

-- the gold for it, out of the Warband bank if you want that
local Fetch

function Fetch(this)
  if (this.trips or 0) >= TRIPS or not TP.CanPay(this.row.buyout) then
    this.state = "poor"
    this.why = this.why or TP.Short(this.row.buyout)
    return
  end

  this.state, this.trips = "gold", (this.trips or 0) + 1
  TP.Draw(this.row.buyout, this.most, function(ok, why, wait)
    if this ~= deal then
      return
    elseif ok then
      this.fetched = GetTime()
      return Return(this)
    elseif wait then
      this.trips = this.trips - 1

      return TP.After(wait, function()
        if this == deal then
          Fetch(this)
        end
      end)
    end

    this.state, this.why = "poor", why or "The gold didn't come."
  end)
end

-- gets everything ready for the click
function Ready(this)
  if not this.row then
    return Find(this)
  elseif GetMoney() < this.row.buyout then
    return Fetch(this)
  end

  this.state = "page"
  TP.Prepare(this.row, false, function(ok, why, gone)
    if this ~= deal then
      return
    elseif ok then
      this.state, this.seen = "ready", GetTime()
    elseif gone and this.key then
      this.was, this.row = this.row.buyout, nil         -- somebody has bought that one, so now another one is the cheapest
      Find(this)
    else
      End(this, false, why)
    end
  end)
end

-- is it still there? The button goes on working meanwhile.
local function Check(this)
  this.seen = GetTime()
  TP.Prepare(this.row, true, function(ok, why, gone)
    if this ~= deal or this.state ~= "ready" or ok then
      return
    elseif gone and this.key then
      this.was, this.row = this.row.buyout, nil
      Find(this)
    else
      End(this, false, why)
    end
  end)
end

-- the click
local function Buy()
  local this = deal

  if not this or this.state ~= "ready" or GetTime() < this.from then
    return
  end

  if TP.BuyNow(this.row, function(ok, why, late)
    End(this, ok, late and "The server didn't answer. Look into your mailbox before you buy another one." or why, late)
  end) then
    this.state = "buying"
  else
    Ready(this)
  end
end

local STATES = {
  looking = "Looking for the cheapest one...",
  gold = "Getting the gold out of Moo's Piggy Bank...",
  back = "The gold is here. Opening the auction house again...",
  page = "Getting it ready...",
  buying = "Buying it...",
}

local function Paint()
  local this = deal
  local row = this and this.row
  local ready = this and this.state == "ready" and GetTime() >= this.from

  UI.Enable(window.yes, ready)

  for _, button in ipairs({ window.no, window.off, window.all }) do
    UI.Enable(button, not this or this.state ~= "buying")
  end

  if window.cancel then
    local count = TP.CountLassos()

    window.all:SetText(format("Cancel all %d lassos", count))
    UI.Show(window.all, count > 1)
  end

  if not this then
    window.state:SetText(UI.GREY .. "Looking for more...|r")
    return
  end

  window.head:SetText(this.title or "Buy this?")
  window.no:SetText(this.no or "Cancel")
  window.note:SetText(this.note or "")
  window.state:SetText(this.state == "poor" and UI.ORANGE .. this.why .. "|r"
    or this.state == "ready" and (this.loud and UI.GREEN .. "It's still there. One click, and it's yours.|r" or "")
    or UI.GREY .. (this.state == "back" and not TP.Owns("auction") and "The gold is here. Talk to the auctioneer again, and it goes on."
    or STATES[this.state]) .. "|r")
  window.have:SetText(this.state ~= "poor" and UI.GREY .. "You have|r " .. TP.Money(GetMoney()) or "")
  window.yes:SetText(row and format("Buy it for %s", TP.Exact(row.buyout)) or "One moment...")

  if not row then
    window.square.link = nil
    window.square.icon:SetTexture(TP.Icon(this.key) or "Interface\\Icons\\INV_Misc_QuestionMark")
    window.name:SetText(this.name)
    window.price:SetText("")
    window.usual:SetText("")
    return
  end

  local usual, what = TP.Usual(row.key)

  window.square.link = row.link
  window.square.icon:SetTexture(row.texture)
  window.name:SetText(TP.Colored(row.name, row.quality) .. (row.count > 1 and "  x" .. row.count or ""))
  window.price:SetText(format("%s%s%s", TP.Exact(row.buyout), row.count > 1 and format("  %s%s for one|r", UI.GREY, TP.Coins(row.unit)) or "",
    row.owner and format("  %sfrom %s|r", UI.GREY, row.owner) or ""))
  window.usual:SetText(usual and format("%s%s usually costs %s%s.", row.unit > usual * 1.5 and UI.ORANGE .. "Careful!|r " or "", what,
    TP.Money(usual), row.count > 1 and " for one" or "") or "")
end

local function Build()
  window = UI.Popup("TradesmanPanelPurchase", WIDTH, HEIGHT, "", "FULLSCREEN_DIALOG")

  local body = CreateFrame("Frame", nil, window)

  body:SetWidth(WIDTH)
  body:SetHeight(HEIGHT)
  window.body = body
  window.head = UI.Label(body, "GameFontNormalLarge", 20, -14, WIDTH - 60)
  window.square = UI.Square(body, 20, -40, 42)
  window.name = UI.Label(body, "GameFontNormal", 74, -40, WIDTH - 94)
  window.name:SetHeight(14)
  window.price = UI.Label(body, "GameFontHighlight", 74, -56, WIDTH - 94)
  window.price:SetHeight(14)
  window.usual = UI.Label(body, "GameFontHighlightSmall", 74, -73, WIDTH - 94)
  window.note = UI.Label(body, "GameFontHighlightSmall", 20, -92, WIDTH - 40)
  window.state = UI.Label(body, "GameFontHighlightSmall", 20, -120, WIDTH - 40)
  window.have = UI.Label(body, "GameFontHighlightSmall", 240, -120, 160, "RIGHT")
  window.yes = UI.Push(body, "", 20, -138, 230, Buy)
  window.no = UI.Quiet(UI.Push(body, "", 260, -138, 140, function() window:Hide() end))
  UI.Tip(window.no, function() return window.cancel and "Not this one" end, "The lasso stays out, but it only rings again when something is "
    .. "cheaper than this one. The cross at the top does the same.")
  window.off = UI.Quiet(UI.Push(body, "Cancel this lasso", 20, -166, 186, function() window.cancel(false) end))
  window.all = UI.Quiet(UI.Push(body, "", 214, -166, 186, function() window.cancel(true) end))
  window.face = UI.Face(window, 300, 0, "HIGH")
  window.clock = 0

  window:SetScript("OnShow", function(self)
    self.face:Fit()
    TP.FaceIsOn(self, self.face:IsShown() and true or false)
  end)

  -- closing it says no, except when the answer to the click is still on its way
  window:SetScript("OnHide", function(self)
    TP.FaceIsOn(self, false)
    resting = false

    if deal and deal.state ~= "buying" then
      End(deal, false)
    end
  end)
  window:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if self.clock < 0.1 then
      return
    end

    self.clock = 0

    local this, now = deal, GetTime()

    if this and this.state == "ready" then
      if not TP.OnPage(this.row) then
        Ready(this)                     -- another search has taken its place
      elseif now - this.seen > LOOK then
        Check(this)
      end
    elseif this and this.state == "poor" and GetMoney() >= this.row.buyout then
      Ready(this)                       -- now there is enough
    end

    if this and this == deal and this.loud and this.rings < RINGS and now >= this.ringAt then
      this.rings, this.ringAt = this.rings + 1, now + RING
      PlaySound("ReadyCheck")
    end

    Paint()
  end)
end

-- Opens the window for something. what: { row: an auction from a search, or key and name for the cheapest auction of an item; title, note, no: the
-- text of the second button; loud: a lasso has caught it, so it rings; cancel(all): turns that lasso off, or all of them; most: copper to take out of the bank in one go; stay: the window stays
-- open after a purchase, because there may be more; done(ok, why, late, row) }. Returns false when it's busy.
function TP.Purchase(what)
  if deal and (what.loud or deal.state == "buying") then
    return false, "One moment, the last one isn't through yet."
  elseif not TP.AtAuction() then
    return false, "Open the auction house first."
  elseif not window then
    Build()
  end

  if deal then
    End(deal, false, "")
  end

  -- the next one of a series comes up in the same place, so you can go on clicking
  local again = resting and what.stay and window:IsShown()

  if not again then
    window:Hide()
  end

  resting, deal, window.cancel = false, what, what.cancel
  what.rings, what.ringAt = again and RINGS or 0, GetTime()
  New(what, not again)
  TP.Hold(true)

  if not again then
    window:ClearAllPoints()

    if what.loud then
      window:SetPoint("TOP", 0, -180)
    else
      window:SetPoint("CENTER", 0, 60)
    end

    local chin = what.loud and TP.opt.face and CHIN or 0

    UI.Show(window.face, chin > 0)
    UI.Show(window.off, what.cancel)
    UI.Show(window.all, what.cancel)
    window.body:ClearAllPoints()
    window.body:SetPoint("TOPLEFT", 0, -chin)
    window:SetHeight(HEIGHT + chin + (what.cancel and MORE or 0))
    window:Show()
  end

  Ready(what)

  if deal == what then
    Paint()
  end

  return true
end

-- the item that a lasso has caught and that waits for a click, or nil
function TP.Caught()
  return deal and deal.loud and deal.row.key or nil
end

-- there's nothing more to come in a series, so the window doesn't have to stay open
function TP.PurchaseEnds()
  if resting then
    window:Hide()
  end
end

-- a lasso has changed, so what it has caught doesn't count any more
function TP.DropCatch()
  if deal and deal.loud and deal.state ~= "buying" then
    End(deal, false, "")
  end

  TP.PurchaseEnds()
end

-- The panel or the auction house has closed. Going on would take away the list that somebody is reading in the game's own window now.
function TP.DropPurchase()
  -- the trip to the Warband bank closes both for a moment, see Return
  if deal and (deal.state == "gold" or deal.state == "back") then
    return
  elseif deal and deal.state ~= "buying" then
    End(deal, false, "")
  end

  TP.PurchaseEnds()
end

TP.On("AUCTION_HOUSE_CLOSED", function()
  if deal and deal.fetched and GetTime() - deal.fetched < 3 and deal.state ~= "buying" then
    Return(deal)                        -- it closes a moment later than the bank
  else
    TP.DropPurchase()
  end
end)
