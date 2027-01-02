-- The page Professions: the recipes of all your professions in one list, the queue with its materials, what has a cooldown, where to farm reagents, and the
-- way to a Tormented Artisan.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local floor, max, min = math.floor, math.max, math.min
local format, lower = string.format, string.lower

local SIDE, GAP = 140, 8                -- the professions at the left
local MAIN = TP.WIDE - SIDE - GAP
local MOST = 8                          -- materials that one recipe can have
local SIDEROOM = 259                    -- for the professions, above the button
local PART = 50                         -- so wide is each of them below the list
local FEW = 3                           -- up to so many of them have room for their names

local view = { parts = {}, trades = {}, filters = {} }
local shown, trade = "recipes", nil     -- which of the views, and the profession that was picked, nil for all of them
local others = false                    -- do the professions show that this character doesn't have?
local text = ""
local only = {}                         -- which filters are on: have, banks, skill, tormented
local BOARD = "board"                   -- stands for a profession: what the call board's dailies ask for, see Dailies.lua
local order, down = "name", false
-- how well a recipe teaches, in the game's four colors, and in words for the tooltip
local SKILL = { optimal = { "warn", "a skill point every time" }, medium = { "gold", "a skill point nearly every time" }, easy = { "good", "a skill point now and then" }, trivial = { "faint", "no skill points any more" } }

-- { name, words, width, tip }
local FILTERS = {
  { "have", "Have materials", 68, "Only what you can make right now, with what's in your bags." },
  { "banks", "With my banks", 66, "What's in your bank, your Extra bank and the Piggy Bank counts, too." },
  { "skill", "Gives skill", 50, "Only recipes that can still give you a skill point." },
  { "tormented", "Tormented", 52, "Only the Tormented ones." },
}

local function Told(ok, why)
  if not ok then
    TP.Tell(why, true)
  end
end

local function Fits(recipe, state)
  if trade and trade ~= BOARD and recipe.trade ~= trade or only.skill and (recipe.other or recipe.kind == "trivial") or only.tormented and not TP.IsTormented(recipe) then
    return false
  elseif (only.have or only.banks) and (only.banks and state.with or state.can) < 1 then
    return false
  end

  return text == "" or TP.HasWord(recipe.name, text)
end

local list, listFrom = {}, nil

-- What a recipe makes, for the game's own tooltip: the item with everything that it does, or the enchant with what it brings (Moophisto's own wish)
local function Shows(recipe)
  return recipe.item and "item:" .. recipe.item or recipe.spell and "enchant:" .. recipe.spell or nil
end

-- and below that what it costs and brings
local function Pays(recipe, state)
  return (not recipe.other and SKILL[recipe.kind] and format("Gives %s.\n", SKILL[recipe.kind][2]) or "") .. (state.cost and format("The materials cost about %s.", TP.Coins(state.cost)) or "Nobody has seen a price for all of its materials yet.") .. (state.value and format(" It brings %s at the auction house.",
    TP.Coins(state.value)) or "") .. (recipe.other and "" or "\nClick: its materials. Right-click: into the queue.")
end

-- what the list shows: { recipe, state }
local function Shown()
  local from = format("%d/%s/%s/%s/%s/%s/%s/%s/%s", TP.turn, trade or "", text, tostring(only.have), tostring(only.banks), tostring(only.skill), tostring(only.tormented), order,
    tostring(down))

  if listFrom == from then
    return list
  end

  list, listFrom = {}, from

  if trade == BOARD then
    for _, one in ipairs((TP.Dailies())) do
      if Fits(one.recipe, one.state) then
        one.link, one.note = Shows(one.recipe), Pays(one.recipe, one.state)
        list[#list + 1] = one
      end
    end
  else
    for _, recipe in ipairs(TP.Recipes()) do
      local state = TP.RecipeState(recipe)

      if Fits(recipe, state) then
        list[#list + 1] = { recipe = recipe, state = state, link = Shows(recipe), note = Pays(recipe, state) }
      end
    end
  end

  if order ~= "name" or down then
    table.sort(list, function(a, b)
      local one, two = lower(a.recipe.name), lower(b.recipe.name)

      if order ~= "name" then
        one, two = a.state[order] or -1e15, b.state[order] or -1e15
      end

      if one ~= two then
        if down then
          return one > two
        end

        return one < two
      elseif a.recipe.name ~= b.recipe.name then
        return a.recipe.name < b.recipe.name
      end

      return a.recipe.spell < b.recipe.spell
    end)
  end

  return list
end

local function SortBy(name)
  down = order == name and not down or order ~= name and name ~= "name"
  order = name
end

local function Picture(recipe)
  return recipe.item and TP.Icon(recipe.item) or select(3, GetSpellInfo(recipe.spell)) or "Interface\\Icons\\" .. TP.Trade(recipe.trade)[3]
end

local function Name(recipe)
  local quality = recipe.item and select(2, TP.Thing(recipe.key))

  return quality and TP.Colored(recipe.name, quality) or recipe.name
end

-- "3", "3 (12)": with what's in the bags, and with the banks as well
local function Often(state)
  return state.with < 1 and UI.GREY .. "-|r" or state.can == state.with and tostring(state.can) or format("%s %s(%d)|r", state.can, UI.GREY, state.with)
end

local function Amount()
  return max(1, tonumber(view.count:GetText()) or 1)
end

-- who makes something that this character can't make: "Alchemy", or the name of the character
local function Elsewhere(recipe)
  return recipe.who or TP.Trade(recipe.trade).title
end

local function AddIt()
  local one = view.chosen

  if one and one.recipe.other then
    TP.BuyThis(one.recipe.name)
  elseif one then
    TP.QueueAdd(one.recipe, Amount())
    TP.Tell(format("%d %s in the queue.", Amount(), one.recipe.name))
  end
end

-- the same, and then it shows what to do for it
local function StepByStep()
  AddIt()

  if view.chosen and not view.chosen.recipe.other then
    TP.opt.queueview = "steps"
    shown = "queue"
    TP.QueueOpened()
    TP.Changed()
  end
end

-- The big button always does what comes next with the recipe that's picked: get the materials, make it, or put it into the queue as long as something is missing. Returns which of them, and its words.
local function Step(one)
  local recipe, state, count = one.recipe, one.state, Amount()
  local wait = not recipe.other and TP.Cooldown(recipe.spell)

  if recipe.other then
    return "add", "Look it up"
  elseif TP.CraftAgain() then
    return "craft", "Click once more"
  elseif not wait and state.can >= count then
    return "craft", count > 1 and format("Craft %d", count) or "Craft it"
  elseif TP.BanksInReach() and (state.with > state.can or TP.Fetching()) then
    return "grab", TP.Fetching() and "Getting them..." or "Grab materials"
  elseif not wait and state.can > 0 then
    return "craft", format("Craft %d", state.can)
  end

  return "steps", "Show me the steps"
end

local function GrabIt()
  local one = view.chosen

  if one and not one.recipe.other then
    Told(TP.Grab(one.recipe.name, one.recipe.parts, Amount()))
  end
end

local function BuyIt()
  local one = view.chosen

  if one and not one.recipe.other then
    TP.BuyParts(one.recipe.name, one.recipe.parts, Amount())
  end
end

local function CraftIt()
  if view.chosen then
    Told(TP.CraftThis(view.chosen.recipe, Amount()))
  end
end

-- what the bar at the bottom says while something is being made
local function Busy(making)
  view.bar:Write(format("Making %s", making.name), making.picks and not making.started and "Now click the item that it goes onto." or format("%d of %d done", making.made, making.all), "", nil)
  view.main:SetText("Stop")
  UI.Enable(view.main, true)
end

-- The recipes

local function BuildRecipes(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.recipes = frame

  -- All of them, yours first, then the call board, and the ones that you don't have yet in gray. The button for reading them is below.
  local side = UI.Box(frame, 0, -26, SIDE, 290)

  view.side = side

  for index = 1, 17 do
    local button = TP.SideRow(side, -3 - (index - 1) * 16, 16, function(self)
      if self.folds then
        others = not others
      else
        trade = self.trade
      end
    end)

    UI.Tip(button, function() return button.board and "Call board" or button.folds and "Others" or button.new end, function() return button.folds and "The professions that this character doesn't have: what each of them is good for, and who teaches it." or button.new and "This character doesn't have it yet. A click says what it's good for, and who teaches it." or "What the daily profession contracts are known to ask for: what you have of it, and who can make it. Make some ahead, then you have them when the board asks." end)
    view.trades[index] = button
  end

  local box = UI.Box(frame, SIDE + GAP, -26, MAIN, 236)

  view.box, view.heads = box, {}

  for _, one in ipairs({ { "name", "Recipe", 37, 60 }, { "can", "Can make", 214, 74, "RIGHT" }, { "cost", "Costs", 292, 66, "RIGHT" }, { "value", "Brings", 362, 66, "RIGHT" },
    { "profit", "Profit", 432, 70, "RIGHT" } }) do
    view.heads[one[1]] = UI.Sorter(box, one[3], -5, one[4], one[2], one[5], function() SortBy(one[1]) end)
  end

  view.star = UI.Hint(box, 80, -6, "The dot", "|cffff8040Orange|r: gives a skill point every time.\n|cffffff00Yellow|r: nearly every time.\n|cff40c040Green|r: now and then.\n|cffa0a0a0Gray|r: never.")
  UI.Tip(view.heads.can, "Can make", "With what's in your bags. In brackets: with your bank, your Extra bank and the Piggy Bank, too.")
  UI.Tip(view.heads.value, "Brings", "What it brings at the auction house, after the fee.")
  view.list = UI.List(box, 1, -23, MAIN - 2, 10, 21, { { 36, 177 }, { 213, 74, "RIGHT" }, { 291, 66, "RIGHT" }, { 361, 66, "RIGHT" }, { 431, 70, "RIGHT" } }, function(row, one)
    local recipe, state = one.recipe, one.state

    row.icon:SetTexture(Picture(recipe))

    if not row.dot then
      row.dot = UI.Art(row, "Dot", 25, -8, 6, 6)
    end

    MooSkin.Fill(row.dot, SKILL[recipe.kind] and SKILL[recipe.kind][1] or "faint")
    row.text[1]:SetText(Name(recipe) .. (one.have and one.have + one.stored > 0 and format("  %s%d there|r", UI.GREEN, one.have + one.stored)
      or recipe.high > 1 and format(" %sx%s|r", UI.GREY, recipe.low == recipe.high and recipe.low or recipe.low .. "-"
      .. recipe.high) or ""))
    row.text[2]:SetText(recipe.other and (recipe.who and UI.ORANGE or UI.GREY) .. Elsewhere(recipe) .. "|r" or Often(state))
    row.text[3]:SetText(state.cost and TP.Money(state.cost) or UI.GREY .. "-|r")
    row.text[4]:SetText(state.value and TP.Money(state.value) or UI.GREY .. "-|r")
    row.text[5]:SetText(not state.profit and UI.GREY .. "-|r" or state.profit >= 0 and "+" .. TP.Coins(state.profit) or UI.GREY .. "-" .. TP.Coins(-state.profit) .. "|r")
  end, function(one, which)
    view.chosen, view.picked = one, true

    if which == "RightButton" and one.recipe.other then
      TP.Tell(format("%s can make this, not this character.", Elsewhere(one.recipe)), true)
    elseif which == "RightButton" then
      TP.QueueAdd(one.recipe, 1)
      TP.Tell(format("%s in the queue.", one.recipe.name))
    end
  end)
  view.none = MooSkin.Ink(UI.Label(box, "GameFontHighlight", 40, -96, MAIN - 80, "CENTER"), "soft")

  -- the materials of the recipe that's picked
  local need = UI.Box(frame, SIDE + GAP, -266, MAIN, 50)

  view.need = need

  for index = 1, MOST do
    local part = UI.Square(need, 14 + (index - 1) * PART, -5, 26)

    part.tick = UI.Art(part, "Tick", 17, -17, 10, 10, "OVERLAY", "good")
    part.count = UI.Label(need, "GameFontHighlightSmall", 2 + (index - 1) * PART, -34, PART, "CENTER")
    part.name = index <= FEW and UI.Label(need, "GameFontHighlightSmall", 45, -11, 94) or nil

    if part.name then
      part.name:SetHeight(13)
    end

    part:SetScript("OnEnter", function(self)
      UI.ShowItem(self, self.link)

      if self.note then
        GameTooltip:AddLine(self.note, 1, 0.82, 0, 1)
        GameTooltip:Show()
      end
    end)
    part:SetScript("OnClick", function(self)
      if not UI.LinkItem(self.link) and self.make then
        TP.QueueAdd(self.make, 1)
        TP.Tell(format("%s in the queue.", self.make.name))
      end
    end)
    view.parts[index] = part
  end

  view.grab = UI.Quiet(UI.Push(need, "Grab materials", MAIN - 116, -4, 110, GrabIt))
  UI.Tip(view.grab, "Grab materials", "Takes exactly what's missing out of your bank, your Extra bank and the Piggy Bank. At any bank, or from anywhere with the Toolbelt's one.")
  view.buy = UI.Quiet(UI.Push(need, "Buy materials", MAIN - 116, -4, 110, BuyIt))
  UI.Tip(view.buy, "Buy materials", "Shows what's still missing after your bags and banks, where it's sold and what it costs. Nothing is bought before you click on the sum.")
  view.add = UI.Quiet(UI.Push(need, "Add to the queue", MAIN - 116, -26, 110, AddIt))
  UI.Tip(view.add, "Add to the queue", "For several things in a row, and for what still has to be bought or farmed. A right-click on a recipe does the same.")

  for _, button in ipairs({ view.grab, view.buy, view.add }) do
    button:SetHeight(20)
  end

  TP.BuildGather(box, need, view.bar, MAIN)
end

-- The list at the left: all of them, those that this character has, the call board, and then the others. Returns the picture of the one that's picked.
local function RefreshSide(trades, all)
  local dailies, mine = TP.Dailies()
  local lines = { { text = "All", number = all > 0 and all or nil, icon = "INV_Misc_Book_09" } }
  local icon

  for _, list in ipairs({ trades, TP.Finders() }) do
    for _, one in ipairs(list) do
      lines[#lines + 1] = { trade = one.name, text = one.title, number = one.rank, icon = one.icon }
    end
  end

  lines[#lines + 1] = { trade = BOARD, text = "Call board", number = format("%d/%d", mine, #dailies), icon = "INV_Scroll_03" }

  local unknown, high = TP.UnknownTrades(), 22

  if unknown[1] and trades[1] then
    lines[#lines + 1] = { folds = true, text = format("Others (%d)", #unknown) }
  end

  for _, one in ipairs(unknown) do
    if others or not trades[1] or one.name == trade then
      lines[#lines + 1] = { trade = one.name, text = one.title, icon = one.icon, new = one.title }
    end
  end

  -- with all of them on the screen each line gets a bit lower
  high = min(high, floor((SIDEROOM) / #lines))

  for index, button in ipairs(view.trades) do
    local line = lines[index]

    UI.Show(button, line)

    if line then
      button:Put(-3 - (index - 1) * high, high)
      button.folds = line.folds
      button.trade, button.board, button.new = line.trade, line.trade == BOARD, line.new
      button.icon:SetTexture(line.folds and "Interface\\AddOns\\MoophistosTradesmanPanel\\" .. (others and "Down" or "Chevron") or "Interface\\Icons\\" .. line.icon)
      button:Paint(line.text, line.number, not line.folds and trade == line.trade, line.new)
      icon = not line.folds and trade == line.trade and "Interface\\Icons\\" .. line.icon or icon
    end
  end

  return icon
end

-- The materials below the list: few of them stand side by side with their names, and many of them closer together, with only a number below each
-- named: how wide each of the few is, or false
local function Spread(named)
  if view.spread == named then
    return
  end

  view.spread = named

  for index, part in ipairs(view.parts) do
    local x = (index - 1) * (named or PART)

    part:ClearAllPoints()
    part:SetPoint("TOPLEFT", named and 12 + x or 14 + x, named and -12 or -5)
    part.count:ClearAllPoints()
    part.count:SetPoint("TOPLEFT", named and 45 + x or 2 + x, named and -25 or -34)
    part.count:SetWidth(named and named - 38 or PART)
    part.count:SetJustifyH(named and "LEFT" or "CENTER")

    if part.name and named then
      part.name:ClearAllPoints()
      part.name:SetPoint("TOPLEFT", 45 + x, -11)
      part.name:SetWidth(named - 38)
    end
  end
end

-- Getting materials out of the banks and buying them stand side by side, with short names, and one of them alone has all of the room
local function Share(grabs, buys)
  local both = grabs and buys and true or false

  if view.both == both then
    return
  end

  view.both = both
  view.grab:SetText(both and "Grab" or "Grab materials")
  view.buy:SetText(both and "Buy" or "Buy materials")
  view.grab:SetWidth(both and 54 or 110)
  view.buy:SetWidth(both and 54 or 110)
  view.buy:ClearAllPoints()
  view.buy:SetPoint("TOPLEFT", MAIN - (both and 60 or 116), -4)
end

local function RefreshRecipes(there)
  local trades, all = TP.Trades(), #TP.Recipes()
  local icon = RefreshSide(trades, all)

  -- one without recipes: what it finds, or how to get it
  view.other = TP.RefreshGather(trade ~= BOARD and trade or nil, text, view.bar, view.main, icon)

  for _, name in ipairs({ "list", "none" }) do
    UI.Show(view[name].frame or view[name], not view.other)
  end

  for _, head in pairs(view.heads) do
    UI.Show(head, not view.other)
  end

  UI.Show(view.star, not view.other)

  for _, filter in pairs(view.filters) do
    UI.Show(filter, not view.other)
  end

  if view.other then
    view.reads = false
    UI.Show(view.read, trades[1])
    UI.Show(view.count, false)
    UI.Show(view.times, false)
    UI.Show(view.grab, false)
    UI.Show(view.buy, false)
    UI.Show(view.add, false)

    for _, part in ipairs(view.parts) do
      part:Hide()
      part.count:SetText("")

      if part.name then
        part.name:SetText("")
      end
    end

    return
  end

  local rows, chosen = Shown(), nil

  for _, one in ipairs(rows) do
    if view.picked and view.chosen and one.recipe.spell == view.chosen.recipe.spell then
      chosen = one
    end
  end

  -- what nobody has clicked follows the list
  view.chosen, view.picked = chosen or rows[1], chosen ~= nil
  view.list.selected = view.chosen
  view.list:Set(rows)

  -- in another order, or with fewer recipes, the one below would be out of sight
  for index, one in ipairs(rows) do
    if one == view.chosen and view.at ~= index then
      view.at = index
      view.list:Reveal(one)
    end
  end

  for name, head in pairs(view.heads) do
    head:Paint(order == name)
  end

  view.none:SetText(rows[1] and "" or trade == BOARD and "Nothing fits this." or not trades[1] and "This character has no profession with recipes yet. A click on one at the left says what it's good for, and who teaches it." or all == 0 and "Press \"Read my professions\". I open each of them once for a moment, and then I know "
    .. "all of your recipes." or "No recipe fits this.")

  local one = view.chosen
  local times = one and not one.recipe.other and Amount() or 1

  Spread(one and #one.recipe.parts <= FEW and (#one.recipe.parts == FEW and 132 or 190) or false)

  for index, part in ipairs(view.parts) do
    local need = one and one.recipe.parts[index]

    UI.Show(part, need)
    part.count:SetText("")

    if part.name then
      part.name:SetText(need and view.spread and TP.Colored(TP.Thing(tostring(need[1])) or "?", select(2, TP.Thing(tostring(need[1]))) or 1) or "")
    end

    if need then
      local have, stored = TP.Have(need[1])
      local want = need[2] * times
      local make = have + stored < want and TP.MadeBy(need[1]) or nil
      local price, vendor = TP.MaterialCost(need[1])

      part.link, part.make = TP.Link(tostring(need[1])), make
      part.icon:SetTexture(TP.Icon(need[1]))
      UI.Show(part.tick, have >= want)
      part.count:SetText(have < want and have + stored >= want and format("%s%d|r/%d", UI.ORANGE, have, want) or format("%d/%d", have, want))
      part.note = format("%s%s%s", stored > 0 and format("%d more in your banks. ", stored) or "", vendor and format("Vendors have it for %s. ", TP.Coins(price)) or price
        and format("One costs about %s. ", TP.Coins(price)) or "", make and "\nYou can make it: a click puts it into the queue." or "")
    end
  end

  local state = one and one.state
  local other = one and one.recipe.other

  view.bar:Write(one and one.recipe.name or "", one and (other and format("%s can make it. You have %d%s.", Elsewhere(one.recipe), one.have, one.stored > 0 and format(", and %d in your banks",
    one.stored) or "") or state.profit and format("%s %s on each, after the fee.", state.profit >= 0 and "You gain" or "You lose", TP.Coins(math.abs(state.profit))) or not one.recipe.item and "This goes onto something of yours. When it's its turn, click the item." or
    "Nobody knows yet what it costs or brings.") or "", "", one and Picture(one.recipe) or nil)
  UI.Show(view.count, one and not other)
  UI.Show(view.times, one and not other)
  -- The first thing to do here is to have the recipes read. As long as nobody has, the big button does that.
  view.reads = trades[1] and all == 0 and trade ~= BOARD or false
  UI.Show(view.read, not view.reads)

  if view.reads then
    view.bar:Write("Your recipes aren't read yet", "That takes a moment, and only the first time.", "", "Interface\\Icons\\INV_Misc_Book_11")
  end

  local making, step, words = TP.Making(), nil, nil

  if one then
    step, words = Step(one)
  end

  view.main:SetText(view.reads and view.read:GetText() or words or "Add to the queue")
  UI.Enable(view.main, (one or view.reads and (not TP.ReadingTrades() or TP.ReadingTrades().more)) and not (step == "grab" and TP.Fetching()))

  -- the two at the right of the materials, as long as the big one isn't just that
  local grabs = one and not other and step ~= "grab" and not view.reads
  local buys = one and not other and not view.reads and TP.ToBuy(one.recipe.parts, times) > 0

  Share(grabs, buys)
  UI.Show(view.grab, grabs)
  UI.Show(view.buy, buys)
  UI.Enable(view.grab, one and not other and not making and not TP.Fetching() and TP.BanksInReach() and select(2, TP.PartsFor(one.recipe.parts, times)) > 0)
  UI.Show(view.add, one and not other and step ~= "add" and not view.reads)

  if making and not view.reads then
    Busy(making)
  end
end

-- The queue

-- What one of the steps says, and what stands at its right
local KINDS = { fetch = "Take", mail = "Collect", buy = "Buy", make = "Make" }

local function StepWords(step)
  local count = step.kind == "make" and step.id and step.count * step.recipe.low or step.count
  local name = step.id and TP.Colored(step.name, select(2, TP.Thing(tostring(step.id)))) or step.name

  if step.kind == "make" and not step.id then
    return format("Do %s%s", name, step.count > 1 and " x" .. step.count or "")
  end

  return format("%s %d %s", KINDS[step.kind], count, name)
end

local function StepSide(step)
  if step.kind == "fetch" then
    return UI.GREY .. "your banks|r"
  elseif step.kind == "mail" then
    return UI.GREY .. "your mailbox|r"
  elseif step.kind == "buy" then
    return step.price and (step.vendor and UI.GREY .. "vendor |r" or "") .. TP.Money(step.price * step.count) or UI.GREY .. "no price yet|r"
  end

  local wait, can = TP.Cooldown(step.recipe.spell), TP.RecipeState(step.recipe).can

  return wait and UI.GREY .. TP.Until(wait) .. "|r" or can >= step.count and UI.GREEN .. "ready|r" or UI.GREY .. TP.Trade(step.recipe.trade).title .. "|r"
end

-- why it's this step and not another one, and what a click does
local function StepTip(step)
  local why, words = step.why, {}

  local function Say(text, ...)
    words[#words + 1] = select("#", ...) > 0 and format(text, ...) or text
  end

  if step.kind == "fetch" then
    Say("It's in your bank, your Extra bank or the Piggy Bank. The button \"Get the materials\" takes all of it out.")
  elseif step.kind == "mail" then
    Say("You've bought it already. It waits in your mailbox.")
  elseif step.kind == "make" then
    Say("Out of %s.", TP.PartsWords(step.recipe, step.count))
  elseif step.vendor then
    Say("Vendors for trade goods have it, %s each.", TP.Coins(step.price))
  elseif step.price then
    Say("About %s each at the auction house.", TP.Coins(step.price))
  else
    Say("I don't know a price for it yet. At the auction house the big button finds out.")
  end

  if step.goal then
    Say("That's what's in your queue.")
  elseif step.kind == "make" and (step.own or 0) > 0 and not why then
    Say("You have everything for it, so there's nothing to buy.")
  elseif why and why.pick then
    Say(why.pick == "buy" and "You want to buy it." or "You want to make it yourself.")
  elseif why and why.made and why.price and why.cost then
    Say("Buying %s would cost %s, making it %s.", why.count > 1 and "those " .. why.count or "it", TP.Coins(why.price * why.count), TP.Coins(why.cost * why.count))
  elseif why and why.made then
    Say("Nobody sells it right now, as far as I know.")
  elseif why and why.other and why.cost and why.price then
    Say("Making it yourself would cost %s, so buying it is cheaper.", TP.Coins(why.cost * why.count))
  end

  Say(step.kind == "buy" and not step.vendor and "\nClick: show it at the auction house." or step.kind == "make" and "\nClick: make it now." or "")

  if why and why.pick then
    Say("Right-click: whatever is cheaper.")
  elseif step.kind == "make" and not step.goal then
    Say("Right-click: rather buy it.")
  elseif why and why.other then
    Say("Right-click: rather make it.")
  end

  return table.concat(words, "\n")
end

local function StepClick(step, which)
  if which == "RightButton" then
    if step.goal or step.kind ~= "make" and step.kind ~= "buy" then
      return
    elseif TP.PlanPicked(step.id) then
      TP.PlanPick(step.id, nil)
    elseif step.kind == "make" then
      TP.PlanPick(step.id, "buy")
    elseif step.why and step.why.other then
      TP.PlanPick(step.id, "make")
    end
  elseif step.kind == "make" then
    Told(TP.CraftThis(step.recipe, step.count))
  elseif step.kind == "fetch" then
    Told(TP.FetchForQueue())
  elseif step.kind == "buy" and not step.vendor then
    TP.BuyThis(step.name)
  end
end

-- also what stands in the bar at the bottom, when nothing can be made yet
local function StepPicture(step)
  return not step and "Interface\\Icons\\INV_Misc_Note_01" or step.kind == "make" and Picture(step.recipe) or TP.Icon(step.id)
end

-- All materials: first out of the banks, then it looks up the rest at the auction house and shows what that costs. Only another click of yours buys it.
local follows                           -- { from = since when, till = until when, opened = the auction house is on its way }

local function Follow()
  local now = GetTime()

  if not follows or now > follows.till or shown ~= "queue" or not TP.QueueInSight() or TP.Making() then
    follows = nil
  elseif TP.Fetching() or next(TP.QueuePlan().fetch) and now < follows.from + 8 then
    TP.After(0.5, Follow)               -- the bags tell a moment later what has come
  elseif next(TP.QueuePlan().fetch) or #TP.PlanWants() == 0 or not (TP.AtAuction() or TP.Owns("auction")) then
    -- something has gone wrong at the bank, or there's nothing to buy
    follows = nil
  elseif TP.AtAuction() then
    follows = nil
    Told(TP.Basket.Craft())
  elseif follows.opened then
    follows = nil
  elseif TP.BeltRest() > 0 then
    -- the Toolbelt wants a moment between two things
    TP.After(TP.BeltRest(), Follow)
  else
    follows.opened = true
    TP.GoHouse("crafts", function() TP.After(0.3, Follow) end)
  end

  TP.Changed()
end

local function GetAll()
  local ok, why = true, nil

  if view.grabs then
    ok, why = TP.FetchForQueue()
  end

  Told(ok, why)

  if ok then
    follows = { from = GetTime(), till = GetTime() + 40 }
    TP.After(0.5, Follow)
  end
end

local function BuildQueue(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.queue = frame

  local left, right = UI.Box(frame, 0, -26, 296, 264), UI.Box(frame, 304, -26, TP.WIDE - 304, 264)

  view.jobs, view.needs = left, right
  UI.Head(left, 26, -7, 180):SetText("To make")
  UI.Head(left, 207, -7, 70, "CENTER"):SetText("How often")
  view.todo = UI.List(left, 1, -23, 294, 11, 21, { { 26, 158 }, { 225, 34, "CENTER" } }, function(row, one)
    if not row.less then
      row.ready = UI.Art(row, "Tick", 190, -5, 11, 11, "ARTWORK", "good")
      row.less = UI.Flat(row, 206, -3, 18, function() TP.QueueSet(row.item.recipe.spell, row.item.count - 1) end)
      row.more = UI.Flat(row, 260, -3, 18, function() TP.QueueSet(row.item.recipe.spell, row.item.count + 1) end)
      row.less:Paint("-")
      row.more:Paint("+")
    end

    row.icon:SetTexture(Picture(one.recipe))
    row.text[1]:SetText(Name(one.recipe))
    row.text[2]:SetText(one.count)
    -- a tick: everything for it is in your bags
    UI.Show(row.ready, one.state.can >= one.count)
  end, function(one, which)
    if which == "RightButton" then
      TP.QueueSet(one.recipe.spell, 0)
    end
  end)
  view.blank = UI.Box(frame, 0, -26, TP.WIDE, 264)
  view.empty = UI.Empty(view.blank, TP.WIDE, 264)

  -- the steps one after the other, or all materials in one list
  view.how = UI.Choice(frame, 340, 0, { { "steps", "Steps", 50, "What to do for it, one after the other: what to take out of your banks, what to buy, and what to make first." }, { "mats", "Materials", 66,
    "Everything that the queue needs, in one list." } }, function() return TP.opt.queueview end, function(value) TP.opt.queueview = value end)
  view.self = UI.Tick(frame, 472, 2, 180, "Make parts myself", function(on)
    TP.opt.makeparts = on
    TP.Turn()
  end)
  UI.Tip(view.self, "Make parts myself", "When a part is missing that you can make, like a bar, a bolt or an ink, it looks for the materials for that in your bags and banks first. When there aren't any, it takes what's cheaper at the "
    .. "auction house: the part, or what it's made of. Without the tick, parts are only bought. A right-click on a step decides it for that thing alone.")
  view.nexts = CreateFrame("Frame", nil, right)
  view.nexts:SetAllPoints()
  UI.Head(view.nexts, 46, -7, 200):SetText("What to do")
  view.steps = UI.List(view.nexts, 1, -23, TP.WIDE - 306, 11, 21, { { 46, 218 }, { 262, 96, "RIGHT" } }, function(row, step)
    if not row.at then
      row.at = UI.Label(row, "GameFontHighlightSmall", 4, -5, 18, "RIGHT")
      row.icon:ClearAllPoints()
      row.icon:SetPoint("TOPLEFT", 26, -2)
    end

    row.at:SetText(step.at)
    MooSkin.Ink(row.at, step.now and "goldink" or "faint")
    row.icon:SetTexture(StepPicture(step))
    row.text[1]:SetText(StepWords(step))
    row.text[2]:SetText(StepSide(step))
  end, StepClick)
  view.all = CreateFrame("Frame", nil, right)
  view.all:SetAllPoints()

  for _, one in ipairs({ { "Material", 26, 130 }, { "Need", 156, 46, "RIGHT" }, { "Bags", 206, 46, "RIGHT" }, { "Banks", 256, 46, "RIGHT" }, { "Missing", 306, 52, "RIGHT" } }) do
    UI.Head(view.all, one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.mats = UI.List(view.all, 1, -23, TP.WIDE - 306, 11, 21, { { 26, 134 }, { 156, 46, "RIGHT" }, { 206, 46, "RIGHT" }, { 256, 46, "RIGHT" }, { 306, 52, "RIGHT" } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.id))
    row.text[1]:SetText(TP.Colored(one.name, select(2, TP.Thing(tostring(one.id)))))
    row.text[2]:SetText(one.need)
    row.tick = row.tick or UI.Art(row, "Tick", 347, -5, 11, 11, "ARTWORK", "good")
    UI.Show(row.tick, one.missing <= 0 and one.coming <= 0)
    row.text[3]:SetText(one.have)
    row.text[4]:SetText(one.stored > 0 and (one.get > 0 and UI.ORANGE or "") .. one.stored .. (one.get > 0 and "|r" or "") or UI.GREY .. "-|r")
    row.text[5]:SetText(one.missing > 0 and one.missing or one.coming > 0 and "in the mail" or "")
  end, function(one, which)
    local steps = which == "RightButton" and one.missing > 0 and TP.WayTo(one.id, one.missing)

    if steps then
      for _, step in ipairs(steps) do
        TP.QueueAdd(step.recipe, step.count)
      end
    elseif which == "RightButton" and one.make and one.missing > 0 then
      TP.QueueAdd(one.make, math.ceil(one.missing / TP.Average(one.make)))
    else
      TP.BuyThis(one.name)
    end
  end)

  -- what one can do about the materials besides the big button, which does the first two of these one after the other
  view.more = UI.Drop(frame, 0, -294, 110, function() return view.ways or {} end, nil, function(way)
    if way == "fetch" then
      Told(TP.FetchForQueue())
    elseif way == "buy" then
      TP.BuyForQueue()
    elseif way == "farm" then
      TP.ShowReagents("queue")
    elseif way == "lasso" then
      local count = TP.LassoForQueue()

      TP.Tell(count > 0 and format("Lasso is out for %s. It looks as long as this panel is open at the auction house.", TP.Plural(count, "material")) or
        "I don't know prices for these yet. Scan the auction house once.", count == 0)
    end
  end, "More ways")
  UI.Tip(view.more, "More ways", "To get the materials: only out of your banks, only by buying, with a lasso, or by farming them.")
  view.clear = UI.Quiet(UI.Push(frame, "Empty it", 118, -294, 70, TP.QueueClear))
  UI.Tip(view.clear, "Empty it", "Takes everything off the queue. Your materials stay where they are.")
  view.board = UI.Tick(frame, 472, -293, 204, "Contracts go in by themselves", TP.QueueContracts)
  UI.Tip(view.board, "Contracts go in by themselves", "As soon as you've taken a profession contract from the call board, what it wants comes into this queue, if you know the recipe. Without the tick none of them do. What's in the queue already stays there until you take it off.")
end

local function RefreshQueue()
  local queue, needs, plan = TP.Queue(), TP.QueueNeeds(), TP.QueuePlan()
  local get, missing, sum, unknown = 0, #plan.buy, plan.cost, plan.unknown
  local making, one, count = TP.Making(), TP.QueueReady()
  local waits                           -- the time until something that has all of its materials can be made again
  local way                             -- how to get something that's missing without buying it
  local buys = TP.Basket.Now(true)      -- something for the queue is just being bought

  for _, need in ipairs(needs) do
    -- "make it out of 20 Eternal Life" is better than buying it
    local steps, from, many = nil, nil, nil

    if need.missing > 0 then
      steps, from, many = TP.WayTo(need.id, need.missing)
      way = way or steps and format("Right-click %s: you can make it out of %d %s.", need.name, many, TP.Thing(tostring(from)) or "?") or nil
    end

    need.tipTitle = need.name
    need.tip = format("%s%s", need.missing > 0 and (need.vendor and format("Vendors have it for %s each.\n\n", TP.Coins(need.price)) or need.price and format("The missing ones cost about %s.\n\n",
      TP.Coins(need.price * need.missing)) or "") or "", "Click: show it at the auction house." .. (steps and format("\nRight-click: make it out of %d %s that you have%s.", many, TP.Thing(tostring(from)) or "?", #steps > 1 and format(", in %d steps",
      #steps) or "") or need.make and need.missing > 0 and "\nRight-click: make it yourself." or ""))
    need.link, need.note = "item:" .. need.id, need.tip
  end

  for _, job in ipairs(queue) do
    local wait = TP.Cooldown(job.recipe.spell)

    job.link = Shows(job.recipe)
    job.tipTitle = job.recipe.name
    job.tip = format("%s%s%s%s", TP.Trade(job.recipe.trade).title, wait and format("\nReady again in %s", TP.Until(wait)) or "", job.from and format("\nFor the contract \"%s\"", job.from) or "",
      "\n\nRight-click: take it off the queue.")
    job.note = job.tip
    waits = waits or job.state.can > 0 and wait or nil
  end

  for _, count_ in pairs(plan.fetch) do
    get = get + count_
  end

  local reach = get > 0 and TP.BanksInReach()

  -- nothing can be made yet, but your banks have some of it
  view.grabs = not making and not one and not buys and reach and not TP.CraftAgain() or false
  -- and when there isn't anything of it there either, it's about the auction house
  view.buys = not making and not TP.CraftAgain() and (buys ~= nil or not one and not reach and #TP.PlanWants() > 0 and (TP.AtAuction() or TP.Owns("auction"))) or false

  for index, step in ipairs(plan.steps) do
    step.at, step.tipTitle, step.tip = index, step.kind == "make" and step.recipe.name or step.name, StepTip(step)
    step.link, step.note = step.kind == "make" and Shows(step.recipe) or step.id and "item:" .. step.id or nil, step.tip
    step.now = one and step.kind == "make" and step.recipe == one.recipe or view.grabs and step.kind == "fetch" or view.buys and step.kind == "buy" and not step.vendor or false
  end

  view.todo:Set(queue)
  view.mats:Set(needs)
  view.steps:Set(plan.steps)
  view.how:Refresh()
  view.self:SetChecked(TP.opt.makeparts)
  UI.Show(view.nexts, TP.opt.queueview ~= "mats")
  UI.Show(view.all, TP.opt.queueview == "mats")
  view.empty:Set(not queue[1] and "Nothing to make yet. Pick a recipe and say how many." or nil, "To the recipes", function() TP.ShowQueue(false) end)
  UI.Show(view.blank, not queue[1])

  for _, piece in ipairs({ view.jobs, view.needs, view.more, view.clear, view.self, view.bar, unpack(view.how.buttons) }) do
    UI.Show(piece, queue[1])
  end

  view.ways = {
    { "fetch", "Only from my banks", tip = get == 0 and "Your banks have nothing for this queue." or reach and "Takes what the queue needs out of your bank, your Extra bank and the Piggy Bank, also ore for bars and the like. It buys nothing."
      or "Go to any bank for this.", off = get == 0 or not reach or TP.Fetching() and true or false },
    { "buy", "Only buy", tip = missing == 0 and "Nothing has to be bought." or "Shows what's missing, where it's sold and what it costs, also from vendors. Nothing is bought before you click on the sum. Your banks stay as they are.",
      off = missing == 0 or buys ~= nil },
    { "farm", "Farm it", tip = "Shows where to get what the queue needs, and tracks what you want to farm.", off = not needs[1] },
    { "lasso", "Lasso what's missing", tip = TP.LASSO .. "This goes up to a fifth above what a material usually costs, until nothing is missing.", off = missing == 0 },
  }
  UI.Enable(view.clear, queue[1] and not making)
  view.board:SetChecked(TP.opt.trade)
  UI.Show(view.count, false)
  UI.Show(view.times, false)

  if making then
    Busy(making)
  elseif follows and not buys then
    view.bar:Write("Getting the materials", TP.Fetching() and "Out of your banks." or "Then you see what the rest costs, before anything is bought.", "", StepPicture(plan.steps[1]))
    view.main:SetText("Getting them...")
    UI.Enable(view.main, false)
  elseif view.buys then
    view.bar:Write(buys and "For your queue" or "Materials are missing", buys and buys.note or format("Buying them costs about %s%s.", TP.Coins(sum), unknown and " and more" or ""), "", StepPicture(plan.steps[1]))
    view.main:SetText(buys and buys.words or "Get the materials")
    UI.Enable(view.main, not buys or buys.can)
  else
    view.bar:Write(one and format("%s%s", one.recipe.name, count > 1 and " x" .. count or "") or waits and format("Ready again in %s", TP.Until(waits)) or queue[1] and "Materials are missing" or "Nothing to make", one and TP.Trade(one.recipe.trade).title
      .. (one.recipe.item and "" or ". Click the item that it goes onto.") or reach and (missing > 0 and sum > 0 and format("First out of your banks. Then the rest for about %s%s, if you say so.", TP.Coins(sum), unknown and " and more" or "") or "They come out of your banks.") or get > 0 and
      "Some of them are in your banks. Go to any bank." or not TP.opt.makeparts and way or missing > 0 and (sum > 0 and format("Buying them costs about %s%s.", TP.Coins(sum), unknown and " and more" or "") or "Nobody knows yet what they cost.") or "", "", one
      and Picture(one.recipe) or StepPicture(plan.steps[1]))
    view.main:SetText(TP.CraftAgain() and "Click once more" or view.grabs and (TP.Fetching() and "Getting them..." or "Get the materials") or "Craft next")
    -- reading that waits for a click of its own isn't in the way
    UI.Enable(view.main, view.grabs and not TP.Fetching() or one and (not TP.ReadingTrades() or TP.ReadingTrades().more))
  end
end

local function Build(page)
  view.tabs = UI.Choice(page, 0, 0, { { "recipes", "Recipes", 58 }, { "queue", "Queue", 60, "What you want to make, and the materials for all of it." }, { "cooldowns", "Cooldowns", 76,
    "Transmutes, prisms and everything else that has a cooldown, for all of your characters. And ore, herbs and boxes to take apart." }, { "reagents", "Reagents", 64,
    "Where to get reagents, Ebonhold's own ones, too, and tracking for those that you farm." }, { "artisan", "Artisan", 54,
    "How to become a Tormented Artisan with each profession, step by step, and what you've done of it." } }, function() return shown end, function(value)
    shown = value

    if value == "queue" then
      TP.QueueOpened()
    end
  end, true)
  view.input = UI.Input(page, 337, 0, 84, 40, "Search", function(words)
    text = words
    TP.Changed()
  end)

  local x = 428

  for _, one in ipairs(FILTERS) do
    view.filters[one[1]] = UI.Flat(page, x, 0, one[3], function() only[one[1]] = not only[one[1]] end)
    view.filters[one[1]]:SetHeight(20)
    view.filters[one[1]].label:ClearAllPoints()
    view.filters[one[1]].label:SetPoint("TOPLEFT", 1, -5)
    UI.Tip(view.filters[one[1]], one[2], one[4])
    x = x + one[3] + 4
  end

  view.bar = UI.Bar(page)
  view.count = UI.Count(view.bar, TP.WIDE - 246, -14, 38, 3, function() TP.Changed() end)
  view.count:SetText("1")
  view.times = UI.Label(view.bar, "GameFontHighlightSmall", TP.WIDE - 202, -19, 40)
  view.times:SetText("times")
  view.main = UI.Big(UI.Push(view.bar, "", TP.WIDE - 158, -8, 150, function()
    if shown == "recipes" and view.other then
      view.other()
    elseif shown == "recipes" and view.reads then
      Told(TP.ReadTrades())
    elseif shown == "recipes" and TP.Making() then
      TP.StopCrafting()
    elseif shown == "recipes" then
      local step = view.chosen and Step(view.chosen)

      if step == "craft" then
        CraftIt()
      elseif step == "grab" then
        GrabIt()
      elseif step == "steps" then
        StepByStep()
      else
        AddIt()
      end
    elseif shown == "artisan" then
      TP.ArtisanNext()
    elseif shown == "reagents" then
      TP.TrackThis()
    elseif shown == "cooldowns" and not TP.Making() then
      Told(TP.MakeSlow())
    elseif TP.Making() then
      TP.StopCrafting()
    elseif view.buys and (TP.Basket.Now(true) or TP.AtAuction()) then
      Told(TP.Basket.Craft())
    elseif view.grabs or view.buys then
      GetAll()
    else
      Told(TP.CraftNext())
    end
  end))
  view.page = page
  BuildRecipes(page)
  BuildQueue(page)
  view.reagents, view.artisan, view.cooldowns = TP.BuildReagents(page), TP.BuildArtisan(page), TP.BuildCooldowns(page)
  view.read = UI.Quiet(UI.Push(view.side, "", 4, -264, SIDE - 8, function() Told(TP.ReadTrades()) end))
  UI.Tip(view.read, "Read my professions", "Opens each of your professions for a moment, without its window, and writes down the recipes. Only needed when you've learned something new.")
end

local function Refresh()
  local queue, job = TP.Queue(), TP.ReadingTrades()

  view.tabs:Refresh()
  view.tabs.buttons[2].label:SetText(#queue > 0 and format("Queue %d", #queue) or "Queue")
  UI.Show(view.recipes, shown == "recipes")
  UI.Show(view.queue, shown == "queue")
  UI.Show(view.reagents, shown == "reagents")
  UI.Show(view.artisan, shown == "artisan")
  UI.Show(view.cooldowns, shown == "cooldowns")
  UI.Show(view.main, true)
  UI.Show(view.bar, true)
  view.bar.note:SetWidth(shown == "artisan" and 440 or 300)
  view.bar.what:SetWidth(shown == "artisan" and 440 or 290)
  UI.Show(view.input, shown == "recipes")

  for name, button in pairs(view.filters) do
    for _, one in ipairs(FILTERS) do
      if one[1] == name then
        button:Paint(one[2], only[name] and "chosen")

        -- one that's off is as quiet as the others of a choice, see UI.Choice
        if not only[name] then
          MooSkin.Fill(button.back, "raised", 0.55)
          MooSkin.Ink(button.label, "soft")
        end
      end
    end

    UI.Show(button, shown == "recipes")
  end

  view.read:SetText(job and (job.more and "Click for " .. TP.Trade(job.list[job.at].name).title or format("Reading %d of %d", min(job.at, #job.list), #job.list)) or "Read my professions")
  UI.Enable(view.read, not job or job.more)

  if shown ~= "reagents" then
    TP.HideReagents()
  end

  if shown ~= "recipes" then
    TP.HideGather()
  end

  if shown == "recipes" then
    RefreshRecipes()
  elseif shown == "queue" then
    RefreshQueue()
  elseif shown == "reagents" then
    UI.Show(view.count, false)
    UI.Show(view.times, false)
    TP.RefreshReagents(view.bar, view.main)
  elseif shown == "cooldowns" then
    UI.Show(view.count, false)
    UI.Show(view.times, false)
    TP.RefreshCooldowns(view.bar, view.main)
  else
    UI.Show(view.count, false)
    UI.Show(view.times, false)
    TP.RefreshArtisan(view.bar, view.main)
  end
end

-- the name of what opens the game's window for recipes: of the profession that you've picked, or else of your first one
local function Recipes()
  local first, picked

  for _, mine in ipairs(TP.Trades()) do
    first, picked = first or mine, mine.name == trade and mine or picked
  end

  return (picked or first) and TP.Trade((picked or first).name).spell or nil
end

TP.Page({
  name = "crafts", title = "Professions",
  about = "The recipes of all your professions, what they need, and a queue.",
  icon = "Trade_Alchemy", place = 6.5,
  game = { on = function() return Recipes() ~= nil and not InCombatLockdown() end, macro = function() return "/cast " .. Recipes() end,
    tip = function() return format("Your recipes for %s the way the game shows them.", Recipes() or "") end },
  build = Build,
  refresh = Refresh,
  hide = function()
    if view.input then
      view.input:ClearFocus()
    end

    TP.Basket.Leave()
    TP.QueueClosed()
  end,
  parts = function()
    local side, box = TP.ArtisanParts()
    local slow, apart = TP.CooldownParts()
    local kinds, things, places = TP.ReagentParts()

    return { read = view.reads and view.main or view.read, list = view.box, filters = { view.page, 428, 2, 248, 24 }, main = view.main, tabs = view.tabs.buttons[2], fetch = view.more, board = view.board,
      need = view.need, count = view.count,
      artisan = view.tabs.buttons[5], artisans = side, steps = box, reagents = view.tabs.buttons[4], cooldowns = view.tabs.buttons[3], slow = slow, apart = apart, kinds = kinds, things = things, places = places }
  end,
})

-- does anybody see the queue right now?
function TP.QueueInSight()
  return view.queue ~= nil and view.queue:IsVisible() and true or false
end

-- which of the views shows, for whoever opens the page with a wish
function TP.ShowQueue(on)
  shown = on and "queue" or "recipes"
  TP.Changed()
end

function TP.ShowCooldowns()
  shown = "cooldowns"
  TP.Changed()
end

function TP.ShowArtisan(name)
  shown = "artisan"
  TP.PickArtisan(name)
  TP.Changed()
end

-- where to get a reagent: its number, the name of a group, "track", or nil for the last one
function TP.ShowReagents(what)
  shown = "reagents"
  TP.PickReagent(what)
  TP.Changed()
end

-- what the call board's dailies ask for
function TP.ShowDailies()
  shown, trade, only = "recipes", BOARD, {}
  TP.Changed()
end

-- the recipes of one profession, with one of the filters
function TP.ShowRecipes(name, filter)
  shown, trade, only = "recipes", name, filter and { [filter] = true } or {}
  TP.Changed()
end

-- are these the recipes that one sees right now?
function TP.ShowsTrade(name)
  return (TP.IsOutOn("crafts") or not TP.IsOut("crafts") and TP.Shows("crafts")) and shown == "recipes" and trade == name and true or false
end

TP.Lines.crafts = function()
  local queue, ready = #TP.Queue(), #TP.ReadyCrafts()

  return queue > 0 and format("%d in the queue", queue) or ready > 0 and UI.GREEN .. format("%d ready|r", ready) or "Recipes, queue"
end
