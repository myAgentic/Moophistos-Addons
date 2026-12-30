-- The right side of Moo's Farm for an affix: how often it drops on each Torment, which raids and dungeons have it, and the button that sends the hand there. The numbers are in Drops.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Farm, Drops = BN.UI, BN.Farm, BN.Drops
local format, gsub = string.format, string.gsub

local ROWS, HIGH = 6, 24
local WIDE = 34                         -- of a button for a Torment
local TOP = 10
local STAGES = { "Normal", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X+" }

local thing, site                       -- the affix as a thing of Moo's Farm, and the raid or dungeon that you've picked

local function Off(one)
  return Farm.Locked(one) or not one.dungeon
end

local function SiteTip(one)
  local late, now = Farm.Locked(one)

  if late then
    return one.place, format("It isn't open yet: it comes with release %d, and the realm is at %d.", late, now)
  end

  return one.place, format("%s.%s", one.count > 0 and table.concat(one.names, ", ") or "Every boss has it", one.dungeon and "\n\nMoophisto leads you to the door." or
    "\n\nI don't know where the door is, so Moophisto stays home.")
end

-- "+0.3", "+3"
local function More(number)
  return number == 0 and "-" or "+" .. gsub(format("%.1f", number), "%.0$", "")
end

-- what the numbers mean, in a few words
local function About(torment)
  local words = thing.kind == "raid" and format("Only raids of release %d have it, every boss and every item the same. A Torment doesn't change that chance, it brings more items.", thing.release)
    or thing.kind == "north" and "Only these dungeons have it, every boss and every item the same. A Torment doesn't change that chance, it brings more items."
    or thing.kind == "rare" and "Any gear can have it, wherever it drops. A Torment doesn't change that chance, it brings more items."
    or format("Any gear can have it. The chance is the one for %s, where it's most often, and from Torment X on it stays the same.", BN.Tongue((select(3, Drops.Chance(thing.affix, torment))) or "?"))

  return BN.Tongue(words) .. " " .. (UnitLevel("player") < 80 and UI.EMBER .. BN.Tongue("Below level 80 only rank I drops.") .. "|r" or thing.kind == "every" and
    BN.Tongue("Ranks II to V need gear of item level 200.") or BN.Tongue("That's rare for everybody, so look at the auction house, too."))
end

-- x: where it begins, w: how wide it is
function BN.DropsView(frame, x, w)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()
  view.icon = UI.Icon(view, x, -2, 32, "ARTWORK")
  view.name = UI.Line(view, "GameFontNormalLarge", x + 40, -2, w - 44)
  view.sum = UI.Line(view, "GameFontHighlightSmall", x + 40, -22, w - 44)
  view.sum:SetTextColor(0.72, 0.67, 0.74)
  view.what = UI.Label(view, "GameFontHighlightSmall", x + 2, -39, w - 4)
  view.what:SetHeight(26)
  view.what:SetJustifyV("TOP")
  view.word = UI.Line(view, "GameFontNormalSmall", x + 2, -70, w - 4)

  local options = {}

  for index, name in ipairs(STAGES) do
    options[index] = { index - 1, name == "Normal" and "-" or name, WIDE, "" }
  end

  view.stages = UI.Choice(view, x, -84, options, Drops.Torment, function(torment) Drops.SetTorment(torment) end, 20)
  view.numbers = {}

  for index, button in ipairs(view.stages.buttons) do
    view.numbers[index] = UI.Line(view, "GameFontHighlightSmall", x + (index - 1) * (WIDE + 3), -106, WIDE, "CENTER")
    UI.Tip(button, index == 1 and "Normal" or format("Torment %s", gsub(STAGES[index], "%+", BN.Tongue(" and higher"))), function()
      local every, more, higher = Drops.Row(index - 1)

      return format("%d%% of all gear has an affix that everyone can use.", every) .. (more > 0 and format("\n\nA boss drops %s items more on average, and their item level is %d higher. Only in raids and Wrath "
        .. "dungeons: everything else drops like on Normal.", gsub(format("%.1f", more), "%.0$", ""), higher) or "")
    end)
  end

  local box = UI.Box(view, x, -122, w, ROWS * HIGH + 21)

  for _, head in ipairs({ { "Where", 8, 140, "LEFT" }, { "Item level", 152, 60, "LEFT" }, { "Bosses", 214, 44, "LEFT" }, { "Any rank", 252, 70, "RIGHT" }, { "Rank V", 322, 70, "RIGHT" } }) do
    local line = UI.Line(box, "GameFontHighlightSmall", head[2], -5, head[3], head[4])

    line:SetText(head[1])
    line:SetTextColor(0.66, 0.6, 0.68)
  end

  view.list = UI.List(box, 1, -19, w - 2, ROWS, HIGH, function(row)
    row.where = UI.Line(row, "GameFontHighlightSmall", 7, -6, 146)
    row.level = UI.Line(row, "GameFontHighlightSmall", 151, -6, 56)
    row.count = UI.Line(row, "GameFontHighlightSmall", 213, -6, 40)
    row.any = UI.Line(row, "GameFontHighlightSmall", 251, -6, 70, "RIGHT")
    row.five = UI.Line(row, "GameFontHighlightSmall", 321, -6, 70, "RIGHT")
  end, function(row, one)
    local torment = Drops.Torment()
    local any, five = Drops.Chance(one.affix, torment)
    local late = Farm.Locked(one)
    local color = Off(one) and UI.GREY or UI.WHITE
    local level = Drops.Level(one, torment)

    row.where:SetText(color .. one.place .. "|r")
    row.level:SetText(color .. (level or BN.Tongue("dungeon")) .. "|r")
    row.count:SetText(color .. (one.count > 0 and one.count or "?") .. "|r")
    row.any:SetText(late and UI.EMBER .. format("release %d", late) .. "|r" or color .. Drops.Words(any) .. "|r")
    row.five:SetText(late and "" or color .. Drops.Words(five) .. "|r")
    one.tipTitle, one.tip = SiteTip(one)
  end, function(one) site = one end)

  view.about = UI.Label(view, "GameFontHighlightSmall", x + 2, -293, w - 4)
  view.about:SetHeight(42)
  view.about:SetJustifyV("TOP")
  view.about:SetTextColor(0.72, 0.67, 0.74)
  view.buy = UI.Button(view, "Buy V", x, -340, 118, function() BN.BuyAffix(thing.affix.family) end, "plain", 30)
  UI.Tip(view.buy, "Buy", "Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.")
  view.go = UI.Button(view, "", x + 124, -340, 176, function()
    if view.on then
      Farm.End()
      BN.SetMode(nil)
    elseif site then
      Farm.Begin(thing, site)
      BN.CloseWindow()
    end
  end, "main", 30)
  UI.Tip(view.go, function() return view.on and "Stop" or "Lead me there" end, function()
    return view.on and "Moophisto is free again." or "Moophisto leads you to the door. The pointer counts the bosses that you've killed there, and says so when something with this affix at rank V is in your bags."
  end)
  view.travel = UI.Button(view, "Teleport", x + 308, -340, 98, function()
    local stone = site and site.dungeon and BN.StoneNear(site.dungeon)

    if stone then
      BN.Go(stone)
    end
  end, "plain", 30)
  UI.Tip(view.travel, "Teleport", function()
    local stone, far = nil, nil

    if site and site.dungeon then
      stone, _, far = BN.StoneNear(site.dungeon)
    end

    return stone and format("To %s. From there it's %s yards.", stone.name, BN.Number(math.floor((far or 0) / 10 + 0.5) * 10)) or "You haven't found a waystone there yet."
  end)

  -- which: the affix as a thing of Moo's Farm
  function view:Refresh(which)
    local affix = which.affix
    local rank, torment = BN.LearnedAffix(affix.family), Drops.Torment()
    local sites, there = Farm.Bosses(which), false

    thing = which

    for _, one in ipairs(sites) do
      there = there or one == site
    end

    site = there and site or sites[1]
    self.icon:SetTexture(affix.icon)
    self.name:SetText(BN.Kind(affix.sort, affix.name))
    self.sum:SetText(format("%s, for %s. %s", BN.Kind(affix.sort), BN.Tongue(Drops.Who(affix)), rank and format("You know rank %s.", BN.ROMAN[rank] or rank) or "You haven't learned it yet."))
    self.what:SetText(format("%sRank V:|r %s.", UI.WHITE, affix.what))
    self.word:SetText(which.kind == "every" and "Gear with an affix that everyone can use, on Normal and by Torment" or "How many items more a boss drops, by Torment")
    self.stages:Refresh()

    for index, line in ipairs(self.numbers) do
      local every, more = Drops.Row(index - 1)

      line:SetText((index - 1 == torment and UI.GOLD or UI.WHITE) .. (which.kind == "every" and every .. "%" or More(more)) .. "|r")
    end

    self.list.selected = site
    self.list:Set(sites, "Nobody has written down yet where it drops.")
    self.about:SetText(which.kind and About(torment) or "Ebonhold has changed its affixes, and I don't know yet where this one drops.")
    self.on = Farm.On() and Farm.Run().thing.id == which.id and Farm.Run().place == site

    local late = site and Farm.Locked(site)

    self.go:Look(self.on and "on" or late and "plain" or "main")
    self.go:Words(self.on and "Stop" or "Lead me there")
    self.go:Usable(site ~= nil and not late and site.dungeon ~= nil)
    self.travel:Usable(site ~= nil and site.dungeon ~= nil and BN.StoneNear(site.dungeon) ~= nil)
    self.buy:Usable((rank or 0) < 5)
  end

  return view
end
