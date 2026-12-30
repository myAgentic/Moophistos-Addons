-- The shopping list: a small window with everything that you've sold on the DP market and still have to buy on the website. An addon can't
-- show a web page inside of the game, so this one stays open in the game while the shop is open in your browser next to it.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local max, min = math.max, math.min
local format = string.format

local ROWS, ROW = 8, 21
local HEAD, FOOT = 56, 56               -- what is above and below the lines

local window

local function Refresh()
  local list, pieces, dp, there, first = {}, 0, 0, 0, nil

  for _, one in ipairs(TP.Shelf()) do
    for _, line in ipairs(one.lines) do
      line.tip = line.good.tip
      line.first = not first and line.there < line.need
      first = first or line.first
      list[#list + 1] = line
      pieces = pieces + line.need - line.there
      dp = dp + (line.need - line.there) * line.good.dp
      there = there + line.there
    end
  end

  window.list:Set(list)
  window:SetHeight(HEAD + max(2, min(ROWS, #list)) * ROW + FOOT)
  window.none:SetText(#list > 0 and "" or "Nothing to buy. When somebody orders from you and both have said yes, it shows up here.")
  window.sum:SetText(#list == 0 and "" or pieces == 0 and UI.GREEN .. "You have everything. Now meet up and trade.|r"
    or format("Still to buy: %s for %s DP.%s", TP.Plural(pieces, "item"), TP.Number(dp), there > 0 and format(" In your bags: %d.", there)
      or ""))
end

local function Build()
  window = UI.Popup("TradesmanPanelShopping", 356, 316, "Shopping list", nil, true)
  UI.Rim(window)
  window:SetScript("OnDragStart", function(self)
    self.moved = true
    self:StartMoving()
  end)

  for _, one in ipairs({ { "Item", 14, 150 }, { "For", 204, 60 }, { "DP", 246, 30, "RIGHT" } }) do
    UI.Label(window, "GameFontNormalSmall", one[2], -42, one[3], one[4]):SetText(one[1])
  end

  window.list = UI.List(window, 8, -HEAD, 340, ROWS, ROW, { { 24, 168 }, { 196, 58 }, { 238, 30, "RIGHT" } }, function(row, line)
    if not row.page then
      row.page = UI.Flat(row, 276, -3, 44, function() TP.OpenLink(TP.ShopLink(row.item.good), "The page of this item in the shop") end)
      UI.Tip(row.page, "Open its page in the shop", "It opens in your browser. If you land on the login page, sign in there and click SHOP at the "
        .. "top.")
      row.have = UI.Label(row, "GameFontHighlightSmall", 270, -5, 56, "CENTER")
      row.have:SetText(UI.GREEN .. "got it|r")
    end

    local all = line.there >= line.need

    row.page:Paint("Buy", line.first and "main" or nil)
    row.icon:SetTexture(TP.GoodIcon(line.good))
    row.text[1]:SetText((all and UI.GREY or "") .. line.good.name .. (line.need > 1 and format(" x%d", line.need) or "")
      .. (line.there > 0 and not all and format("  %s%d there|r", UI.GREEN, line.there) or ""))
    row.text[2]:SetText(line.order.with)
    row.text[3]:SetText(TP.Number(line.need * line.good.dp))
    UI.Show(row.page, not all)
    UI.Show(row.have, all)
  end)
  window.none = UI.Label(window, "GameFontHighlightSmall", 40, -64, 276, "CENTER")

  -- what's below the lines goes along with the lower edge
  local low = CreateFrame("Frame", nil, window)

  low:SetPoint("BOTTOMLEFT")
  low:SetWidth(356)
  low:SetHeight(FOOT)
  window.sum = UI.Label(low, "GameFontHighlightSmall", 14, -6, 328)
  local shop = UI.Quiet(UI.Push(low, "Open the shop", 12, -24, 130, function() TP.OpenLink(TP.ShopLink(), "Ebonhold's shop") end))

  UI.Tip(shop, "Open the shop", "Bought items tick themselves off when they're in your bags. With the game in a window you see this list and the "
    .. "shop side by side.")
  UI.Quiet(UI.Push(low, "My orders", 150, -24, 100, function() TP.GoOrders() end))

  local clock = 0

  window:SetScript("OnUpdate", function(_, elapsed)
    clock = clock + elapsed

    if clock > 0.5 then
      clock = 0
      Refresh()
    end
  end)
end

function TP.ShowShopping()
  if not window then
    Build()
  end

  Refresh()

  -- Its lower edge stays above the steps and the buttons of the order. "I have the items" is one of them.
  if not window.moved then
    window:ClearAllPoints()

    if TP.Visible() then
      window:SetPoint("BOTTOMRIGHT", TradesmanPanelWindow, "TOPRIGHT", -10, -274)
    else
      window:SetPoint("RIGHT", -30, 40)
    end
  end

  window:Show()
end

function TP.CloseShopping()
  if window then
    window:Hide()
  end
end

