-- The right side of Moo's Farm for an affix: how often it drops on each Torment, which raids and dungeons have it, and the button that sends the hand there. The numbers are in Drops.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Farm, Drops, Skin = BN.UI, BN.Farm, BN.Drops, MooSkin
local format, gsub = string.format, string.gsub

local ROWS, HIGH = 6, 22
local WIDE = 32                         -- of a button for a Torment
local STAGES = { "Normal", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X+" }

local LINES = 177                       -- how far down the names of the columns are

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
  return number == 0 and "0" or "+" .. gsub(format("%.1f", number), "%.0$", "")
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

-- small and quiet: a heading above a column, or a second line
local function Quiet(parent, x, y, width, justify)
  return Skin.Ink(UI.Line(parent, "GameFontHighlightSmall", x, y, width, justify), "soft")
end

-- x: where it begins, w: how wide it is
function BN.DropsView(frame, x, w)
  local view = CreateFrame("Frame", nil, frame)

  view:SetAllPoints()

  local box = UI.Box(view, x, 0, w, LINES + 17 + ROWS * HIGH + 2)

  view.icon = UI.Icon(box, 10, -11, 34, "ARTWORK")
  view.name = UI.Line(box, "GameFontNormalLarge", 54, -11, w - 64)
  view.sum = Quiet(box, 54, -32, w - 64)
  view.what = UI.Label(box, "GameFontHighlightSmall", 10, -52, w - 20)
  view.what:SetHeight(26)
  view.what:SetJustifyV("TOP")
  -- what one has to do comes before all numbers
  view.about = UI.Label(box, "GameFontHighlightSmall", 10, -81, w - 20)
  view.about:SetHeight(34)
  view.about:SetJustifyV("TOP")
  Skin.Ink(view.about, "soft")
  view.word = Quiet(box, 10, -119, w - 20)

  local options = {}

  for index, name in ipairs(STAGES) do
    options[index] = { index - 1, name == "Normal" and "N" or name, WIDE, "" }
  end

  view.stages = UI.Choice(box, 10, -135, options, Drops.Torment, function(torment) Drops.SetTorment(torment) end, 20)
  view.numbers = {}

  for index, button in ipairs(view.stages.buttons) do
    view.numbers[index] = UI.Line(box, "GameFontHighlightSmall", 10 + (index - 1) * (WIDE + 3), -158, WIDE, "CENTER")
    UI.Tip(button, index == 1 and "Normal" or format("Torment %s", gsub(STAGES[index], "%+", BN.Tongue(" and higher"))), function()
      local every, more, higher = Drops.Row(index - 1)

      return format("%d%% of all gear has an affix that everyone can use.", every) .. (more > 0 and format("\n\nA boss drops %s items more on average, and their item level is %d higher. Only in raids and Wrath "
        .. "dungeons: everything else drops like on Normal.", gsub(format("%.1f", more), "%.0$", ""), higher) or "")
    end)
  end

  for _, head in ipairs({ { "Where", 10, 138, "LEFT" }, { "Item level", 152, 60, "LEFT" }, { "Bosses", 214, 44, "LEFT" }, { "Any rank", 248, 70, "RIGHT" }, { "Rank V", 318, 70, "RIGHT" } }) do
    Quiet(box, head[2], -LINES, head[3], head[4]):SetText(head[1])
  end

  view.list = UI.List(box, 1, -LINES - 17, w - 2, ROWS, HIGH, function(row)
    row.where = UI.Line(row, "GameFontHighlightSmall", 9, -5, 140)
    row.level = Quiet(row, 151, -5, 56)
    row.count = Quiet(row, 213, -5, 40)
    row.any = UI.Line(row, "GameFontHighlightSmall", 247, -5, 70, "RIGHT")
    row.five = UI.Line(row, "GameFontHighlightSmall", 317, -5, 70, "RIGHT")
  end, function(row, one)
    local torment = Drops.Torment()
    local any, five = Drops.Chance(one.affix, torment)
    local late = Farm.Locked(one)
    local off = Off(one)
    local level = Drops.Level(one, torment)

    row.where:SetText(one.place)
    row.level:SetText(level or "dungeon")
    row.count:SetText(one.count > 0 and one.count or "-")
    row.any:SetText(late and UI.EMBER .. format("release %d", late) .. "|r" or any > 0 and Drops.Words(any) or "-")
    row.five:SetText(late and "" or five > 0 and Drops.Words(five) or "-")
    Skin.Ink(row.where, off and "faint" or "ink")
    Skin.Ink(row.level, off and "faint" or "soft")
    Skin.Ink(row.count, (off or one.count <= 0) and "faint" or "soft")
    Skin.Ink(row.any, (off or any <= 0) and "faint" or "ink")
    Skin.Ink(row.five, (off or five <= 0) and "faint" or "ink")
    one.tipTitle, one.tip = SiteTip(one)
  end, function(one) site = one end)

  view.buy = UI.Button(view, "", x, -340, 118, function() BN.BuyAffix(thing.affix.family) end, "plain", 30)
  view.buy:Words(BN.Speak("Buy rank %s", BN.ROMAN[5]))
  UI.Tip(view.buy, "Buy", "Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.")
  view.go = UI.Button(view, "", x + 126, -340, 172, function()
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
  view.travel = UI.Button(view, "Teleport", x + 306, -340, 98, function()
    local stone = site and site.dungeon and BN.StoneNear(site.dungeon)

    if stone then
      BN.Go(stone)
    end
  end, "plain", 30)
  UI.Tip(view.travel, "Teleport", function()
    return BN.StoneWords(site and site.dungeon)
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
    self.name:SetText(affix.name)
    self.sum:SetText(BN.Speak("%s, for %s. %s", BN.Tongue(BN.Kind(affix.sort)), BN.Tongue(Drops.Who(affix)), BN.Tongue(rank and format("You know rank %s.", BN.ROMAN[rank] or rank) or "You haven't learned it yet.")))
    self.what:SetText(format("%sRank V:|r %s.", UI.WHITE, affix.what))
    self.word:SetText(which.kind == "every" and "Chance of an affix on gear, by Torment" or "How many items more a boss drops, by Torment")
    self.stages:Refresh()

    for index, line in ipairs(self.numbers) do
      local every, more = Drops.Row(index - 1)

      line:SetText(which.kind == "every" and every .. "%" or More(more))
      Skin.Ink(line, index - 1 == torment and "ink" or "soft")
    end

    self.list.selected = site
    self.list:Set(sites, "Nobody has written down yet where it drops.")
    self.about:SetText(which.kind and About(torment) or "Ebonhold has changed its affixes, and I don't know yet where this one drops.")
    self.on = Farm.On() and Farm.Run().thing.id == which.id and Farm.Run().place == site

    local late = site and Farm.Locked(site)

    UI.Go(self.go, self.on, not late)
    self.go:Usable(site ~= nil and not late and site.dungeon ~= nil)
    self.travel:Usable(site ~= nil and site.dungeon ~= nil and BN.StoneNear(site.dungeon) ~= nil)
    self.buy:Usable((rank or 0) < 5)
  end

  return view
end
