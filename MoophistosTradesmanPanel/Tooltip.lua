-- What tooltips say about an item: its price at the auction house and what's left of it after the fee, what a vendor pays, where it's
-- better to sell it, who of your characters needs a tome for a build and who knows it, and which boss drops it.

local _, TP = ...

local format = string.format

local R, G, B = 1, 0.7, 0.28            -- the color of the words at the left
local MOST = 4                          -- so many characters that need a tome have a line of their own

-- is it soulbound? That's one of the first lines.
local function Bound(tooltip)
  local name = tooltip:GetName()

  for index = 2, math.min(tooltip:NumLines(), 6) do
    local line = _G[name .. "TextLeft" .. index]
    local text = line and line:GetText()

    if text and (text == ITEM_SOULBOUND or text == ITEM_ACCOUNTBOUND or text == ITEM_BIND_TO_ACCOUNT or text == ITEM_BIND_QUEST) then
      return true
    end
  end

  return false
end

-- Ebonhold's own addon cuts the mark out of the tooltip of Torment gear and leaves an empty line where it was. Next to an empty line the game doesn't know where to put the next one,
-- so everything after it ends up somewhere else on the screen, next to the box. With a blank in it the line has a place again.
local function Mend(tooltip)
  for index = 2, tooltip:NumLines() do
    local line = _G[tooltip:GetName() .. "TextLeft" .. index]

    if line and (line:GetText() or "") == "" then
      line:SetText(" ")
      line:Show()
    end
  end
end

-- a character in the color of its class
local function Name(name, class)
  local color = RAID_CLASS_COLORS[class or ""]

  return color and format("|cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, name) or name
end

local function Add(tooltip)
  local _, link = tooltip:GetItem()
  local key = TP.Key(link)

  if not TP.opt or tooltip.tradesman or not key or not (TP.opt.tips or TP.opt.why or TP.opt.where) then
    return
  end

  -- three ticks in the settings, and each of them counts for itself
  local tips = TP.opt.tips

  tooltip.tradesman = true

  local bound, id = Bound(tooltip), TP.Id(key)
  local price, when, basis, wanted = TP.Fair(key)
  local vendor, affix = TP.Vendor(link), TP.Affix(key)
  local late = TP.Late(link)            -- the game doesn't know it yet, see Core.lua
  local lines = {}

  local function Line(left, right)
    lines[#lines + 1] = { left, right }
  end

  if late then
    Line("No details yet", late > 2 and "the server doesn't answer, I keep asking" or "the server hasn't sent them, I ask again")
  end

  if tips and price and not bound then
    local low = TP.Value(key)

    Line(wanted and "Worth" or "Auction house", format("%s%s, you get %s", wanted and "about " or "", TP.Money(price), TP.Money(TP.Net(price))))

    -- somebody's typo, or a bargain
    if low and low < price then
      Line(" ", format("|cff60e070the cheapest was %s|r", TP.Money(low)))
    end
  end

  -- what a V is worth, and whether it's news for this character. On something soulbound it can still be taken out.
  if tips and affix then
    local known, one, wants = TP.KnowsAffix(affix.key), TP.Price(affix.key), TP.BuildWants(affix.key)

    Line(affix.name, format("%s%s", one and one.low and format("from %s", TP.Money(one.low)) or "no price yet",
      not TP.AffixSuits(affix, TP.me.class) and ", only for " .. TP.AffixClass(affix) or known and ", you know it"
      or known == false and ", |cff60e070you don't know it yet|r" or ""))

    if wants then
      Line("Your build", wants == "new" and "|cffffd100wants this affix, so learn it|r" or "|cff60e070wants this affix, and you know it|r")
    end

    if select(9, GetItemInfo(link)) == "INVTYPE_2HWEAPON" then
      Line(" ", "It counts double on a two-handed weapon, but not with Titan's Grip.")
    end

    if price and basis ~= affix.key then
      Line(" ", "The thing itself is worth more.")
    end
  end

  if tips and vendor > 0 then
    Line("Vendor", TP.Money(vendor))
  end

  -- what every raid boss drops on Ebonhold, and nobody explains
  local part = tips and TP.Fragment(id)

  if part then
    Line("Drops from", table.concat(part.from, ", "))
    Line("Chance", "40% on Normal, 60% from Torment I,")
    Line(" ", "80% from IV, 90% from VIII, 100% from X")
    Line(format("%d make a relic", part.need), format("you have %d", part.have))

    if part.ring then
      Line("Good for", "|cffff8000a legendary ring|r: with an epic titanium ring, on the affix anvil")
    end
  end

  -- is it protected, and why? Or can it go?
  local fate = TP.opt.why and TP.FateOf(link)

  if fate and fate.state then
    for index, words in ipairs(fate.lines) do
      Line(index > 1 and " " or fate.state == "protected" and "|cff60e070Protected|r" or fate.state == "good" and "|cff60e070Worth keeping|r" or "|cffff9040Not needed|r", words)
    end

    if fate.sells and fate.state ~= "protected" then
      Line(" ", (fate.sells == "auto" and "|cffff9040gets sold by itself|r" or "|cffff9040goes with your junk|r") .. ", Alt-click protects it")
    end
  end

  if tips then
    if TP.Auto(id) then
      local what, stays = TP.Auto(id), not late and TP.AutoStays(link) or nil

      if what == "trash" then
        for _, one in ipairs(late and {} or (select(2, TP.TrashFind()))) do
          stays = stays or one.link == link
        end

        Line("Moo Delete", late and "it waits for its details" or stays and "|cff60e070it stays|r" or "it gets deleted")
      else
        Line("Auto-sell list", late and "it waits for its details" or stays and "|cff60e070it stays|r: " .. TP.STAYS[stays] or what == "sell" and "a vendor gets it" or "it gets disenchanted")
      end
    elseif TP.MooMoney.Rule(id) then
      Line("MooMoney", ({ house = "goes up for sale", store = "goes to your bank", leave = "stays with you" })[TP.MooMoney.Rule(id)])
    end

    -- while nobody knows whether it's soulbound or what a vendor pays, there's nothing to compare
    if price and not bound and not late then
      local where, more = TP.Where(key)

      if where == "vendor" and TP.Learner(id) then
        Line("Better", "|cff4fa3fflearn it|r")
      else
        Line("Better at", (where == "auction" and "|cff60e070the auction house|r" or "|cffff9040a vendor|r") .. (more > 0 and vendor > 0
          and ", +" .. TP.Money(more) or ""))
      end
    end

    if price and when then
      Line("Price seen", TP.Ago(when))
    end

    local really = not bound and TP.ReallyWords(key)

    if really then
      Line("Really sold", "|cff60e070" .. really .. "|r")
    end

    local tome = TP.Tome(id)
    local needs, any = TP.NeededBy(id)

    for index, one in ipairs(needs) do
      if index <= MOST then
        Line(index == 1 and "Needed by" or " ", format("%s for %s%s%s", Name(one.name, one.class), one.builds[1], one.builds[2] and format(" and %s", #one.builds > 2 and #one.builds - 1 .. " more"
          or one.builds[2]) or "", one.unsure and ", if it isn't known there" or ""))
      elseif index == #needs then
        Line(" ", format("and %d more of your characters", #needs - MOST))
      end
    end

    if any and not needs[1] then
      Line("Needed by", "none of your builds")
    end

    wanted = tome and TP.Wanted(id)

    if wanted then
      Line("Builds", wanted.count == 0 and "none wants it" or format("%d of %d want it%s", wanted.count, wanted.of, TP.WantedBy(wanted) and ", " .. TP.WantedBy(wanted) or ""))
    end

    if tome then
      local yes, no = TP.WhoKnows(id)

      if #yes > 0 then
        Line("Known by", table.concat(yes, ", "))
      end

      if #no > 0 then
        Line("Can learn it", table.concat(no, ", "))
      end
    end

    for index, drop in ipairs(TP.Drops(id)) do
      if index <= 2 then
        Line(index == 1 and "Drops from" or " ", format("%s, %s, %s", drop.boss, drop.place, TP.Often(drop)))
      end
    end

    if tome and not TP.Drops(id)[1] then
      Line("Drops", TP.Source(id))
    end

    if TP.Drops(id)[1] and TP.IsOpen(TP.Drops(id)[1]) == false then
      Line(" ", "|cffff9040That raid isn't open yet.|r")
    end

    local before = TP.TotalOf((GetItemInfo(link)))

    if before and before.sold > 0 then
      Line("You've sold", format("%d%s", before.sold, before.average and format(", for about %s each", TP.Money(before.average)) or ""))
    end
  end

  local where = TP.opt.where and TP.WhereWords(affix and key or tostring(id))

  if where then
    Line("You have", where)
  end

  if lines[1] then
    Mend(tooltip)
  end

  for index, line in ipairs(lines) do
    if index == 1 then
      tooltip:AddLine(" ")
    end

    tooltip:AddDoubleLine(line[1], line[2], R, G, B, 1, 1, 1)
  end

  if lines[1] then
    tooltip:Show()
  end
end

TP.OnStart(function()
  for _, tooltip in ipairs({ GameTooltip, ItemRefTooltip }) do
    tooltip:HookScript("OnTooltipSetItem", function(self) TP.Safe(Add, self) end)
    tooltip:HookScript("OnTooltipCleared", function(self) self.tradesman = nil end)
  end
end)
