-- The tab Gear on the page By the Tomes: every place of your body at the left with what's still missing there, and at the right what others wear for such
-- a build, the enchant, the gems and the affix, with a button for everything that can be done right here.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Gear = BN.UI, BN.Gear
local format, lower = string.format, string.lower

local LEFT, HIGH, ROWS = 172, 22, 9
local OTHERS = 3                        -- pieces of others that show

local view, part
local chosen = 1                        -- the slot that you look at

-- what a piece of others is called, in the color of its quality when the game knows it
local function Name(item, name)
  local known, _, quality = GetItemInfo(item)
  local color = known and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]

  return (color and color.hex or UI.WHITE) .. (known or name or "Item " .. item) .. "|r"
end

local function BuildRight()
  local x, wide = LEFT + 10, view.wide - LEFT - 18

  part.title = UI.Line(view, "GameFontNormal", x, -5, wide - 60)
  part.now = CreateFrame("Button", nil, view)
  part.now:SetPoint("TOPLEFT", x, -21)
  part.now:SetWidth(wide)
  part.now:SetHeight(14)
  part.now.text = UI.Line(part.now, "GameFontHighlightSmall", 0, -1, wide)
  part.now:SetScript("OnEnter", function(self)
    if self.slot then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetInventoryItem("player", self.slot)
      GameTooltip:Show()
    end
  end)
  part.now:SetScript("OnLeave", function() GameTooltip:Hide() end)
  part.head = UI.Line(view, "GameFontHighlightSmall", x, -39, wide)
  Skin.Ink(part.head, "soft")
  part.others, part.lines = {}, {}

  for index = 1, OTHERS do
    local row = CreateFrame("Button", nil, view)

    row:SetPoint("TOPLEFT", x, -53 - (index - 1) * 14)
    row:SetWidth(wide)
    row:SetHeight(14)
    row.name = UI.Line(row, "GameFontHighlightSmall", 0, -1, wide - 62)
    row.count = UI.Line(row, "GameFontHighlightSmall", wide - 60, -1, 60, "RIGHT")
    row:SetScript("OnEnter", function(self)
      if self.item then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.item .. ":0:0:0:0:0:0:0:80")
        GameTooltip:Show()
      end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    part.others[index] = row
  end

  for index, name in ipairs({ "enchant", "gems", "affix" }) do
    part.lines[name] = { UI.Line(view, "GameFontHighlightSmall", x, -99 - (index - 1) * 16, 48), UI.Line(view, "GameFontHighlightSmall", x + 50, -99 - (index - 1) * 16, wide - 50) }
    part.lines[name][1]:SetText(name == "enchant" and "Enchant" or name == "gems" and "Gems" or "Affix")
    Skin.Ink(part.lines[name][1], "soft")
  end

  -- the game doesn't tell the name of every enchant. Then its number is in the tooltip.
  part.nameless = CreateFrame("Frame", nil, view)
  part.nameless:SetPoint("TOPLEFT", x + 50, -97)
  part.nameless:SetWidth(wide - 50)
  part.nameless:SetHeight(16)
  part.nameless:EnableMouse(true)
  UI.Tip(part.nameless, "Enchant", function() return BN.Speak("Its number is %d.", part.nameless.number or 0) end)

  part.what = UI.Label(view, "GameFontHighlightSmall", x + 50, -146, wide - 50)
  part.what:SetHeight(26)
  part.what:SetJustifyV("TOP")
  Skin.Ink(part.what, "soft")
  part.wear = UI.Button(view, "Wear the better one", x, -177, 128, function()
    local one = view.look
    local ok, why

    if one and one.better then
      ok, why = Gear.Wear(one.better, one.slot)
    end

    if why then
      BN.Say(why)
    end
  end, "main", 20)
  UI.Tip(part.wear, function() return view.look and view.look.better and view.look.better.name end, function()
    return view.look and view.look.better and format("From your bags. For the stats of this build it's %d%% better than what you wear.", view.look.better.more)
  end)
  part.put = UI.Button(view, "", x + 132, -177, wide - 132, function()
    local one = view.look
    local affix = one and one.affix

    if affix and view.buys then
      BN.BuyAffix(affix.family)
    elseif affix then
      Gear.AskPut(one)
    end
  end, "plain", 20)
  UI.Tip(part.put, function() return view.buys and "Buy" or "Enhance" end, function()
    return view.buys and "Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first."
      or "At an Enchanted Anvil with its window open, or anywhere with the Portable Affix-Anvil from Ebonhold's shop. You must have learned the affix."
  end)
end

local function Build(parent, wide, high)
  view, part = CreateFrame("Frame", nil, parent), {}
  view:SetAllPoints()
  view.wide = wide
  part.places = UI.List(view, 1, -2, LEFT, ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 7, -5, 58)
    row.state = UI.Line(row, "GameFontHighlightSmall", 62, -5, 96, "RIGHT")
  end, function(row, item)
    row.name:SetText(item.name)
    row.state:SetText(item.state)
  end, function(item) chosen = item.slot end)

  local line = view:CreateTexture(nil, "BORDER")

  Skin.Fill(line, "line")
  line:SetPoint("TOPLEFT", LEFT + 3, 0)
  line:SetPoint("BOTTOMLEFT", LEFT + 3, 0)
  line:SetWidth(1)
  line:SetHeight(1)
  Skin.Hair(line)
  BuildRight()
end

-- the short word for a place in the list
local function State(one, counts)
  if not counts then
    return one.others[1] and Name(one.others[1].item, one.others[1].name) or UI.GREY .. "any|r"
  elseif not one.worn then
    return UI.GREY .. "empty|r"
  elseif #one.todo > 1 then
    return UI.EMBER .. #one.todo .. " things to do|r"
  end

  return one.todo[1] and UI.EMBER .. (one.better and "better in bags" or one.todo[1]) .. "|r" or UI.GREEN .. "fine|r"
end

local function DrawPlace(one, counts)
  local worn = counts and one.worn or nil
  local color = worn and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[worn.quality]

  part.title:SetText(one.place[2])
  part.now.slot = worn and one.slot or nil
  part.now.text:SetText(not counts and "" or worn and format("You: %s%s|r %s", color and color.hex or "", worn.name, UI.GREY .. "(" .. worn.level .. ")|r") or UI.GREY .. "You wear nothing there.|r")
  part.head:SetText(one.others[1] and (one.top and "What the top players wear" or "What others wear") or "Nobody has told what goes here.")

  for index, row in ipairs(part.others) do
    local other = one.others[index]

    row.item = other and other.item
    UI.Show(row, other)

    if other then
      row.name:SetText(Name(other.item, other.name))
      row.count:SetText(other.own and UI.WHITE .. "in the build|r" or UI.GREY .. (other.of > 1 and format("%d of %d", other.count, other.of) or BN.Plural(other.count, "player")) .. "|r")
    end
  end

  -- the enchant: what they have there, and whether you have one
  local words = one.enchant and Gear.EnchantWords(one.enchant, one.enchantItem or worn and worn.id)
  local yours = worn and worn.enchant ~= 0 and Gear.EnchantWords(worn.enchant, worn.id)

  part.lines.enchant[2]:SetText(worn and worn.enchant ~= 0 and UI.GREEN .. (yours or "you have one") .. "|r" .. (words and words ~= yours and one.enchant ~= worn.enchant and UI.GREY ..
    ", they: " .. words .. "|r" or "") or one.enchant and (counts and UI.EMBER or UI.WHITE) .. (words or "an enchant I can't name yet") .. "|r" or UI.GREY .. "none needed|r")

  part.nameless.number = not (worn and worn.enchant ~= 0) and not words and one.enchant or nil
  UI.Show(part.nameless, part.nameless.number)

  local gem = one.gem and one.gem[2]

  part.lines.gems[2]:SetText(worn and worn.empty > 0 and UI.EMBER .. BN.Plural(worn.empty, "empty socket") .. "|r" .. (gem and ": " .. gem or "") or worn and #worn.gems > 0 and UI.GREEN .. BN.Plural(
    #worn.gems, "gem") .. "|r" or not counts and gem and gem .. " in every socket" or UI.GREY .. "no socket|r")

  local affix = one.affix

  if affix then
    part.lines.affix[2]:SetText(UI.WHITE .. affix.name .. "|r  " .. (not counts and "" or affix.full and UI.GREEN .. "V, it's on|r" or affix.right and UI.WHITE .. "you have rank " .. (BN.ROMAN[
      affix.now] or affix.now) .. "|r" or affix.rank and UI.WHITE .. "rank " .. (BN.ROMAN[affix.rank] or affix.rank) .. " learned|r" or UI.GREY .. "not learned yet|r"))
    part.what:SetText((counts and worn and worn.double and UI.WHITE .. "Counts double, because it's two-handed.|r " or "") .. affix.what)
  else
    local now = worn and worn.affix and BN.Affix(worn.affix)
    local kinds = {}

    for digit in string.gmatch(one.place[3], "%d") do
      kinds[#kinds + 1] = BN.Kind(tonumber(digit), lower(BN.SORTS[tonumber(digit)]))
    end

    part.lines.affix[2]:SetText(now and UI.WHITE .. now.name .. "|r" or UI.GREY .. "none on the list|r")
    part.what:SetText("Goes here: " .. (#kinds == 5 and "every kind" or table.concat(kinds, " or ")) .. "." .. (one.slot == 16 and " It counts double on a two-handed weapon." or ""))
  end

  local ready = counts and affix and not affix.full and (affix.rank or 0) > affix.now

  -- who doesn't know it yet can buy something that has it
  view.buys = affix ~= nil and not ready and not (counts and (affix.full or affix.rank == 5))
  UI.Show(part.wear, counts and one.better)
  UI.Show(part.put, ready or view.buys)
  part.what:SetHeight((ready or view.buys or counts and one.better) and 26 or 52)

  if ready then
    part.put:Words(Gear.Putting() and "One moment..." or "Enhance")
    part.put:Usable(not Gear.Putting())
  elseif view.buys then
    part.put:Words(format("Buy %s V", affix.name))
    part.put:Usable(true)
  end
end

-- parent, how wide it is
function BN.GearView(parent, wide)
  Build(parent, wide)

  function view:Draw(build, mine)
    -- what you wear only counts for a build of your class
    local counts = build.class == BN.class
    local all = Gear.All(build)
    local list, look = {}, nil

    for _, one in ipairs(all) do
      local item = { slot = one.slot, name = one.place[2], state = State(one, counts) }

      list[#list + 1] = item
      part.places.selected = one.slot == chosen and item or part.places.selected
      look = one.slot == chosen and one or look
    end

    part.places:Set(list, "")
    self.look = look

    if look then
      DrawPlace(look, counts)
    end
  end

  return view
end
