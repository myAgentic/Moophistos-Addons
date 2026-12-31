-- Moophisto's own page: raw materials against what's made of them, and the lassos for the raw ones. There's no door to it in the menu, only the small bull next to the title, and that one is only there with his key.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI, Refine = TP.UI, TP.Refine
local format = string.format

local page = { all = false, mine = false }

local function Picked()
  for _, one in ipairs(page.list and page.list.items or {}) do
    if page.picked == one.way then
      return one
    end
  end
end

-- "2 Saronite Ore", "3 Fel Iron Bar + 2 Eternium Bar"
local function From(way)
  local words = {}

  for index, part in ipairs(way.parts) do
    words[index] = format("%d %s", part[2], GetItemInfo(part[1]) or "?")
  end

  return table.concat(words, " + ")
end

local function Percent(one)
  local color = one.fits and UI.GREEN or one.percent > 0 and UI.GOLD or UI.ORANGE

  return color .. format("%d%%", one.percent) .. "|r"
end

local function Build(frame)
  local set = Refine.Set()
  local box = UI.Box(frame, 0, 0, TP.WIDE, 314)

  UI.Label(box, "GameFontHighlightSmall", 10, -11, 60):SetText("At least")
  page.profit = UI.Count(box, 58, -6, 34, 4, function(text)
    set.profit = tonumber(text) or 50
    TP.Turn()
  end)
  UI.Label(box, "GameFontHighlightSmall", 98, -11, 150):SetText("% profit after the fee, and")
  page.sold = UI.Count(box, 250, -6, 40, 5, function(text)
    set.sold = tonumber(text) or 100
    TP.Turn()
  end)
  UI.Label(box, "GameFontHighlightSmall", 296, -11, 120):SetText("sold in 24 hours")
  page.alls = UI.Tick(box, 400, -6, 110, "Show all", function(on)
    page.all = on
    TP.Turn()
  end)
  UI.Tip(page.alls, "Show all", "Also what doesn't bring enough right now, or hasn't sold often enough.")
  page.mines = UI.Tick(box, 500, -6, 170, "Only what I can make", function(on)
    page.mine = on
    TP.Turn()
  end)
  UI.Tip(page.mines, "Only what I can make", "What one of your characters can make, as soon as its professions have been read on the page Professions, and what everybody can put together with a right-click.")

  for _, one in ipairs({ { "Refined", 28, 150 }, { "Made of", 186, 170 }, { "Raw costs", 356, 74, "RIGHT" }, { "Sells for", 434, 74, "RIGHT" }, { "Profit", 512, 52, "RIGHT" }, { "Sold 24 h", 568, 84, "RIGHT" } }) do
    UI.Label(box, "GameFontNormalSmall", one[2], -34, one[3], one[4]):SetText(one[1])
  end

  page.list = UI.List(box, 1, -48, TP.WIDE - 2, 13, 20, { { 27, 152 }, { 185, 172 }, { 341, 88, "RIGHT" }, { 421, 88, "RIGHT" }, { 511, 52, "RIGHT" }, { 567, 84, "RIGHT" } }, function(row, one)
    local name, _, quality = GetItemInfo(one.item)
    local out = one.way.count

    row.icon:SetTexture(TP.Icon(tostring(one.item)))
    row.text[1]:SetText(TP.Colored(name or "?", quality or 1) .. (out ~= 1 and " x" .. out or ""))
    row.text[2]:SetText(UI.GREY .. From(one.way) .. "|r")
    row.text[3]:SetText(one.cost and TP.Coins(one.cost) or UI.GREY .. "?|r")
    row.text[4]:SetText(one.price and (one.real and "" or UI.GREY) .. TP.Coins(one.price * out) .. (one.real and "" or "|r") or UI.GREY .. "?|r")
    row.text[5]:SetText(one.percent and Percent(one) or UI.GREY .. "?|r")
    row.text[6]:SetText(one.sold and one.sold > 0 and TP.Number(one.sold) or UI.GREY .. "none|r")
    row.link = TP.Link(tostring(one.item))
  end, function(one)
    page.picked = one.way
    TP.Changed()
  end)
  page.none = UI.Label(box, "GameFontHighlight", 120, -130, 440, "CENTER")

  local bar = UI.Bar(frame)

  page.bar = bar
  UI.Label(bar, "GameFontHighlightSmall", 352, -19, 60, "RIGHT"):SetText("Pieces")
  page.want = UI.Count(bar, 418, -14, 46, 6, function(text)
    set.want = tonumber(text) or 200
  end)
  UI.Tip(page.want, "Pieces", "So many of each raw material at the most.")
  page.snipe = UI.Big(UI.Push(bar, "", 496, -8, 172, function()
    local snipes, one = Refine.Snipes(), Picked()

    if one then
      local on = TP.WareLasso(GetItemInfo(one.raw) or "")

      if on and on.refine then
        for _, part in ipairs(one.way.parts) do
          Refine.Stop(GetItemInfo(part[1]))
        end
      else
        TP.Tell(Refine.Snipe({ one }) > 0 and (TP.AtAuction() and "It lies in wait for that now. Leave this window open, and it rings when there's something." or "As soon as this window is open at the auction house it "
          .. "lies in wait for that.") or "There's nothing to wait for: a vendor has all of it, or one of your contracts wants it already.")
      end
    elseif snipes[1] then
      Refine.Stop()
    else
      Refine.Snipe(page.list.items)
    end

    TP.Changed()
  end))
end

local function Refresh()
  local list = Refine.List(page.all, page.mine)
  local fits = 0

  for _, one in ipairs(list) do
    fits = fits + (one.fits and 1 or 0)
  end

  page.alls:SetChecked(page.all)
  page.mines:SetChecked(page.mine)
  page.list.selected = nil

  for _, one in ipairs(list) do
    page.list.selected = page.list.selected or page.picked == one.way and one or nil
  end

  -- the ways are made anew each time, so the same one is found by what's in it
  for _, one in ipairs(not page.list.selected and page.picked and list or {}) do
    if one.item == page.picked.item and one.raw == page.picked.parts[1][1] then
      page.picked, page.list.selected = one.way, one
      break
    end
  end

  page.picked = page.list.selected and page.picked or nil
  page.list:Set(list)

  local set = Refine.Set()
  local one, snipes = Picked(), Refine.Snipes()
  local heard = TP.SalesHeard()

  page.none:SetText(#list == 0 and format("Nothing brings %d%% and has sold %d times in 24 hours right now.\n\n%s", set.profit, set.sold, heard < 5 and format("So far %s told what sold. The list fills up as more players have this version, and as "
    .. "soon as the auction house has been scanned.", TP.Plural(heard, "player has", "players have")) or "Try smaller numbers above, or Show all.") or "")

  if one then
    local on = TP.WareLasso(GetItemInfo(one.raw) or "")
    local words = {}

    for _, part in ipairs(one.way.parts) do
      words[#words + 1] = one.most[part[1]] and format("%s up to %s", GetItemInfo(part[1]) or "?", TP.Coins(one.most[part[1]])) or nil
    end

    on = on and on.refine and on or nil
    page.bar:Write(GetItemInfo(one.item) or "?", on and format("Lies in wait: %d of %d bought", on.got or 0, on.want) or words[1] and table.concat(words, ", ") or "Nobody knows a price for all of it.", "", TP.Icon(tostring(one.item)))
    page.snipe:SetText(on and "Stop waiting" or "Snipe the raw ones")
    UI.Enable(page.snipe, on or words[1])
  else
    page.bar:Write(snipes[1] and format("%s lie in wait", TP.Plural(#snipes, "raw material")) or format("%s", TP.Plural(fits, "thing fits", "things fit")), snipes[1] and "One click for each that's cheap enough. Leave this open at the "
      .. "auction house." or format("What the raw ones may cost leaves %d%%.", set.profit), "", "Interface\\Icons\\INV_Ingot_08")
    page.snipe:SetText(snipes[1] and "Stop all of them" or "Snipe all that fit")
    UI.Enable(page.snipe, snipes[1] or fits > 0)
  end

  UI.Look(page.snipe, (snipes[1] and not one or one and TP.WareLasso(GetItemInfo(one.raw) or "")) and "quiet" or "main")
  UI.Big(page.snipe)
end

TP.Page({
  name = "refine", title = "Raw and refined",
  about = "What raw materials cost, and what's left when they're refined.",
  icon = "INV_Ingot_08", place = 12, secret = true,
  build = Build,
  refresh = Refresh,
  show = function()
    local set = Refine.Set()

    page.profit:SetText(tostring(set.profit))
    page.sold:SetText(tostring(set.sold))
    page.want:SetText(tostring(set.want))
  end,
})
