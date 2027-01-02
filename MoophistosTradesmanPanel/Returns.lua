-- Expired auctions: what nobody wanted comes out of the mail and goes to a vendor, with one click or by itself (Moophisto's wish, December 30, 2026). History.lua says what has come out of
-- such a mail. What you've taken back yourself isn't meant, that usually goes up for sale once more. Things that you keep or that are protected only go when you say so, and so does what
-- others pay a lot for. With the Toolbelt's vendor all of that works from anywhere, and without it the things wait for the next vendor.

local _, TP = ...

local UI = TP.UI
local max, min = math.max, math.min
local concat, sort = table.concat, table.sort
local format = string.format

local Returns = {}

TP.Returns = Returns

local DAYS = 3                          -- so long it's remembered what has come back
local CALM = 1.5                        -- seconds after the last one, before anything is sold by itself
local ANSWER = 2.5                      -- and until one can see what the server has taken
local ROWS, HIGH, WIDE = 9, 20, 500

-- why something stays, in words
local WHY = { kept = "you keep it", protected = "protected", own = "Ebonhold's own item", better = "better than yours", affix = "it has a V affix", dust = "for the disenchanter",
  wish = "on your wishlist", build = "your build wants it", nothing = "a vendor pays nothing", mixed = "lies together with your own" }

local popup
local ticked = {}                       -- bag * 100 + slot -> what you've said about it in the window
local lastAt = -99                      -- when the last one has come back
local busy = false                      -- something is being sold right now

-- the key of a thing -> { count, at }: what has come back to this character
local function Notes()
  if type(TP.me.returns) ~= "table" then
    TP.me.returns = {}
  end

  return TP.me.returns
end

-- Is it one of the mails that this is about?
function Returns.Meant(word)
  return word == "Expired"
end

-- one more has come out of the mail
function Returns.Came(key, count)
  local note = Notes()[key]

  if type(note) ~= "table" or time() - (tonumber(note.at) or 0) > DAYS * 86400 then
    note = { count = 0 }
    Notes()[key] = note
  end

  note.count, note.at = (tonumber(note.count) or 0) + count, time()
  lastAt = GetTime()
  Returns.Soon(CALM)
end

-- What of it lies in the bags: { { bag, slot, link, key, id, name, count, quality, texture, value = what a vendor pays, worth = what others pay after the fee, or nil, why = the reason to keep it,
-- or nil, never = no vendor buys it, goes = it's going to be sold }, ... }, and what the vendor pays for all that goes
function Returns.Find()
  local stacks, list, sum = {}, {}, 0

  TP.EachItem(function(bag, slot, link, count, locked)
    local key = TP.Key(link)

    if type(Notes()[key]) == "table" and not locked then
      stacks[key] = stacks[key] or {}
      stacks[key][#stacks[key] + 1] = { bag = bag, slot = slot, link = link, key = key, id = TP.Id(key), count = count }
    end
  end)

  for key, note in pairs(Notes()) do
    local left = type(note) == "table" and tonumber(note.count) or 0

    if left <= 0 or time() - (tonumber(note.at) or 0) > DAYS * 86400 then
      Notes()[key] = nil
    else
      sort(stacks[key] or {}, function(a, b) return a.count > b.count end)

      -- of the same thing you can have some of your own in the bags, so it only takes as many as have come back
      for _, one in ipairs(stacks[key] or {}) do
        local name, _, quality, _, _, _, _, _, _, texture = GetItemInfo(one.link)
        local price = TP.Fair(key)

        if name and (one.count <= left or left > 0 and #stacks[key] == 1) then
          one.name, one.quality, one.texture = name, quality or 1, texture
          one.value, one.worth = TP.Vendor(one.link) * one.count, price and TP.Net(price) * one.count or nil
          one.never = one.value == 0
          one.why = one.never and "nothing" or one.count > left and "mixed" or not TP.opt.returnsall and TP.Kept(key) or nil
          one.dear = not one.why and TP.opt.returnsdear > 0 and (one.worth or 0) > TP.opt.returnsdear * 10000 or nil

          local said = ticked[one.bag * 100 + one.slot]

          one.goes = not one.never and (said and said.link == one.link and said.on or not (said and said.link == one.link) and not one.why and not one.dear) or false
          sum = sum + (one.goes and one.value or 0)
          left = left - one.count
          list[#list + 1] = one
        end
      end
    end
  end

  sort(list, function(a, b)
    if a.goes ~= b.goes then
      return a.goes
    elseif a.value ~= b.value then
      return a.value > b.value
    end

    return a.bag * 100 + a.slot < b.bag * 100 + b.slot
  end)

  return list, sum
end

-- how many of them lie in the bags
function Returns.Count()
  return TP.me and next(Notes()) and #(Returns.Find()) or 0
end

local function Going(list)
  local goes = {}

  for _, one in ipairs(list) do
    if one.goes then
      goes[#goes + 1] = one
    end
  end

  return goes
end

local function Names(list)
  local names = {}

  for index = 1, min(#list, 5) do
    names[index] = list[index].link .. (list[index].count > 1 and " x" .. list[index].count or "")
  end

  return concat(names, ", ") .. (#list > 5 and format(" and %d more", #list - 5) or "")
end

-- they're gone, so nobody has to remember them any more
local function Forget(list)
  for _, one in ipairs(list) do
    local note = Notes()[one.key]

    if note then
      note.count = note.count - one.count

      if note.count <= 0 then
        Notes()[one.key] = nil
      end
    end
  end
end

local function Lies(one)
  return GetContainerItemLink(one.bag, one.slot) == one.link
end

local function Told(gone)
  local copper = 0

  for _, one in ipairs(gone) do
    copper = copper + one.value
  end

  if gone[1] then
    Forget(gone)
    TP.Say("Sold to a vendor, because nobody wanted it at the auction house: %s, for %s.", Names(gone), TP.Money(copper))
  end
end

-- The Toolbelt's vendor sells by the number of an item. So that's only good for things that have nothing else like them in the bags.
local function Alone(list)
  local all, mine = {}, {}

  TP.EachItem(function(_, _, link)
    local id = TP.Id(TP.Key(link))

    all[id] = (all[id] or 0) + 1
  end)

  for _, one in ipairs(list) do
    mine[one.id] = (mine[one.id] or 0) + 1
  end

  for id, count in pairs(mine) do
    if all[id] ~= count then
      return false
    end
  end

  return true
end

-- Sells these. byItself: without a click, so no window may open for it. Returns false and why not.
local function Sell(list, byItself)
  if busy or TP.Selling() then
    return false, "I'm already at it."
  elseif not list[1] then
    return false, "There's nothing to sell."
  elseif UnitIsDeadOrGhost("player") then
    return false, "Not while you're dead."
  end

  local function Done()
    local gone = {}

    for _, one in ipairs(list) do
      if not Lies(one) then
        gone[#gone + 1] = one
      end
    end

    busy = false
    Told(gone)
    TP.Changed()

    if #gone < #list and not byItself then
      TP.Tell(format("%s not sold. The next vendor takes the rest.", TP.Plural(#list - #gone, "thing was", "things were")), true)
    end
  end

  if TP.AtVendor() then
    busy = true

    local ok, why = TP.SellItems(list, Done)

    busy = ok and true or false

    return ok, why
  elseif not TP.Owns("vendor") then
    return false, "Go to any vendor for this. With the Toolbelt's one it works from anywhere."
  elseif Alone(list) then
    local ids, known = {}, {}

    for _, one in ipairs(list) do
      if not known[one.id] then
        known[one.id] = true
        ids[#ids + 1] = one.id
      end
    end

    sort(ids)

    if TP.SellIds(ids) then
      busy = true
      TP.After(ANSWER, Done)

      return true
    end
  elseif byItself then
    return false, "Some of them lie together with your own, so this needs a vendor with a window."
  end

  -- a vendor with a window sells exactly the right ones, so the Toolbelt opens one
  busy = true

  local ok, why = TP.SellFromHere(list, function()
    Done()

    if TP.AtVendor() then
      CloseMerchant()
    end
  end)

  busy = ok and true or false

  -- when no vendor opens, nobody says so
  if ok then
    TP.After(15, function()
      if busy and not TP.Selling() then
        busy = false
      end
    end)
  end

  return ok, why
end

-- by itself, a moment after the last one has come out of the mail, and at every vendor
local soon = false

function Returns.Soon(seconds)
  if soon or not TP.opt.returns then
    return
  end

  soon = true
  TP.After(seconds, function()
    soon = false

    if not TP.opt.returns or not next(Notes()) then
      return
    elseif TP.Mailing() or GetTime() - lastAt < CALM or TP.Selling() or busy then
      return Returns.Soon(1)
    elseif UnitAffectingCombat("player") then
      return
    end

    local list = Going((Returns.Find()))

    if list[1] then
      Sell(list, true)
    end
  end)
end

TP.On("MERCHANT_SHOW", function() Returns.Soon(1) end)
TP.On("PLAYER_REGEN_ENABLED", function() Returns.Soon(2) end)
TP.OnStart(function() TP.After(8, function() Returns.Soon(1) end) end)

-- how many of the mails that show right now have something in them that this is about
function Returns.Waiting()
  local count = 0

  for _, mail in ipairs(TP.AtMail() and TP.Mails() or {}) do
    count = count + (Returns.Meant(mail.word) and mail.items > 0 and mail.cod == 0 and mail.items or 0)
  end

  return count
end

-- The window: what has come back, what goes and what stays, and how it should be from now on

local function Refresh()
  local list, sum = Returns.Find()
  local goes = Going(list)

  popup.list:Set(list)
  popup.none:SetText(list[1] and "" or TP.Mailing() and "One moment, it's on its way out of your mailbox..." or "Nothing that came back is in your bags any more.")
  popup.all:SetChecked(TP.opt.returnsall)
  popup.itself:SetChecked(TP.opt.returns)
  popup.dear:SetChecked(TP.opt.returnsdear > 0)
  popup.go:SetText(goes[1] and format("Sell %s: %s", TP.Plural(#goes, "thing"), TP.Money(sum)) or "Sell them")
  UI.Enable(popup.go, goes[1] and not busy)
  popup.note:SetText(goes[1] and not TP.AtVendor() and not TP.Owns("vendor") and UI.ORANGE .. "This needs a vendor. With the Toolbelt's one it works from anywhere.|r" or "")
end

local function Build()
  popup = UI.Popup("TradesmanPanelReturns", WIDE, 372, "Expired auctions: sell to a vendor", nil, nil, true)
  UI.Label(popup, "GameFontHighlightSmall", 20, -38, WIDE - 40):SetText("A click on a line takes it out, or puts it back in. On one that no vendor pays for it opens the window to delete it.")

  local box = UI.Box(popup, 18, -58, WIDE - 36, ROWS * HIGH + 26)

  for _, head in ipairs({ { "Item", 48, 180 }, { "Vendor pays", 232, 84, "RIGHT" }, { "", 326, 130 } }) do
    UI.Head(box, head[2], -7, head[3], head[4]):SetText(head[1])
  end

  popup.list = UI.List(box, 1, -23, WIDE - 38, ROWS, HIGH, { { 48, 186 }, { 232, 84, "RIGHT" }, { 326, 128 } }, function(row, one)
    if not row.tick then
      UI.Mark(row, 4, -(HIGH - 16) / 2)
      row.icon:ClearAllPoints()
      row.icon:SetPoint("LEFT", 26, 0)
    end

    UI.Show(row.square, not one.never)
    UI.Show(row.tick, one.goes)
    row.icon:SetTexture(one.texture)
    row.icon:SetAlpha(one.goes and 1 or 0.45)
    row.text[1]:SetText((one.goes and TP.Colored(one.name, one.quality) or UI.GREY .. one.name .. "|r") .. (one.count > 1 and " x" .. one.count or ""))
    row.text[2]:SetText((one.goes and "" or UI.GREY) .. TP.Money(one.value))
    row.text[3]:SetText(one.why and UI.ORANGE .. (WHY[one.why] or "you keep it") .. "|r" or one.dear and UI.ORANGE .. "others pay " .. TP.Coins(one.worth) .. "|r" or one.worth and UI.GREY .. "others pay " .. TP.Coins(one.worth) .. "|r" or "")
  end, function(one)
    if one.why == "mixed" then
      TP.Tell("They lie in one stack with your own. Split it first, then the right ones can go.", true)
    elseif one.never then
      -- what no vendor takes can only be deleted, and that has a window of its own
      popup:Hide()
      TP.Excess.Open()
    else
      ticked[one.bag * 100 + one.slot] = { link = one.link, on = not one.goes }
    end
  end)
  popup.none = UI.Label(box, "GameFontHighlight", 40, -84, WIDE - 116, "CENTER")

  popup.all = UI.Tick(popup, 18, -270, 300, "Protected things and those that I keep, too", function(on)
    TP.opt.returnsall = on
    ticked = {}
  end)
  UI.Tip(popup.all, "Protected things, too", "Without the tick these stay with you: what you've protected with an alt-click, what you keep, what's better than yours, and what your build or your wishlist wants.")
  popup.dear = UI.Tick(popup, 18, -290, 300, "Not what others pay more for than", function(on)
    TP.opt.returnsdear = on and (tonumber(popup.input:GetText()) or 0) > 0 and tonumber(popup.input:GetText()) or on and 100 or 0
    popup.input:SetText(TP.opt.returnsdear > 0 and tostring(TP.opt.returnsdear) or "")
    ticked = {}
  end)
  UI.Tip(popup.dear, "Not what others pay more for", "An auction that was only too dear can still be worth a lot. This goes by the prices at the auction house, for the whole stack and after the fee.")
  popup.input = UI.Input(popup, 262, -290, 54, 7, "", function(words)
    local gold = tonumber(words)

    if gold and gold > 0 and gold ~= TP.opt.returnsdear then
      TP.opt.returnsdear = gold
      ticked = {}
    end
  end)
  UI.Label(popup, "GameFontHighlightSmall", 322, -295, 60):SetText("gold")
  popup.itself = UI.Tick(popup, 18, -310, 440, "Do this by itself from now on, whenever something comes back", function(on)
    TP.opt.returns = on
    Returns.Soon(1)
  end)
  UI.Tip(popup.itself, "By itself", "As soon as you've taken expired auctions out of your mailbox, they go to the Toolbelt's vendor, without this window. When you don't have that one, they go to the next vendor that you talk to. The chat says what was sold.")
  popup.go = UI.Golden(UI.Push(popup, "", 18, -336, 220, function()
    local ok, why = Sell(Going((Returns.Find())))

    if ok then
      popup:Hide()
    else
      TP.Tell(why, true)
    end
  end))
  popup.note = UI.Label(popup, "GameFontHighlightSmall", 250, -336, WIDE - 268)
  popup:SetScript("OnShow", function() ticked = {} end)
  popup.clock = 0
  popup:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if self.clock > 0.25 then
      self.clock = 0
      Refresh()
    end
  end)
end

function Returns.Open()
  if not popup then
    Build()
  end

  popup.input:SetText(TP.opt.returnsdear > 0 and tostring(TP.opt.returnsdear) or "")
  popup:Show()
  popup:Raise()
  Refresh()
end

-- The button: everything out of the mails for expired auctions, and then the window. With the tick for it, it's sold right away.
function Returns.Click()
  if TP.Mailing() then
    return TP.StopMail()
  end

  local function After(done, why)
    TP.Tell(why or TP.MailSummary(done), why)

    if not TP.opt.returns and Returns.Count() > 0 then
      Returns.Open()
    end
  end

  if TP.AtMail() and Returns.Waiting() > 0 or not TP.AtMail() and TP.Owns("mail") and Returns.Count() == 0 then
    local ok, why = TP.MailFromHere(After, { kind = "back", word = "Expired" })

    if not ok then
      TP.Tell(why, true)
    end
  elseif Returns.Count() > 0 then
    Returns.Open()
  else
    TP.Tell(TP.AtMail() and "No expired auctions in your mailbox." or "Go to a mailbox first, there your expired auctions are.", true)
  end
end

-- the words for that button, and whether it can do something
function Returns.Words()
  local waiting, count = Returns.Waiting(), Returns.Count()
  local all = max(0, waiting + count)

  return all > 0 and format("Expired to vendor: %d", all) or "Expired to vendor", all > 0 or not TP.AtMail() and TP.Owns("mail") and true or false
end
