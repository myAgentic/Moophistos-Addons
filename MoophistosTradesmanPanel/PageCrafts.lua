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

local view = { parts = {}, trades = {}, filters = {} }
local shown, trade = "recipes", nil     -- which of the views, and the profession that was picked, nil for all of them
local text = ""
local only = {}                         -- which filters are on: have, banks, skill, tormented
local BOARD = "board"                   -- stands for a profession: what the call board's dailies ask for, see Dailies.lua
local order, down = "name", false
local SKILL = { optimal = "|cffff8040", medium = "|cffffff00", easy = "|cff40c040", trivial = "|cffa0a0a0" }

-- { name, words, width, tip }
local FILTERS = {
  { "have", "Have materials", 104, "Only what you can make right now, with what's in your bags." },
  { "banks", "With my banks", 104, "What's in your bank, Extended bank and Moo's Piggy Bank counts, too." },
  { "skill", "Gives skill", 82, "Only recipes that can still give you a skill point." },
  { "tormented", "Tormented", 82, "Only the Tormented ones." },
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
        list[#list + 1] = one
      end
    end
  else
    for _, recipe in ipairs(TP.Recipes()) do
      local state = TP.RecipeState(recipe)

      if Fits(recipe, state) then
        list[#list + 1] = { recipe = recipe, state = state }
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
  return state.with < 1 and UI.GREY .. "-|r" or state.can == state.with and UI.GREEN .. state.can .. "|r" or format("%s%d|r %s(%d)|r", state.can > 0 and UI.GREEN or UI.GREY, state.can,
    UI.ORANGE, state.with)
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

-- The recipes

local function BuildRecipes(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.recipes = frame

  local side = UI.Box(frame, 0, -26, SIDE, 290)     -- eleven professions, all of them, and the button below

  view.side = side

  for index = 1, #TP.TRADES + 2 do
    local button = UI.Flat(side, 4, -4 - (index - 1) * 21, SIDE - 8, function(self) trade = self.trade end)

    button:SetHeight(20)
    button.icon = UI.Icon(button, 3, -3, 14)
    button.label:ClearAllPoints()
    button.label:SetPoint("TOPLEFT", 21, -5)
    button.label:SetWidth(SIDE - 34)
    button.label:SetJustifyH("LEFT")
    UI.Tip(button, function() return button.board and "Call board" end, "What the daily profession contracts are known to ask for: what you have of it, and who can make it. Make some ahead, then you have them when the board asks.")
    view.trades[index] = button
  end

  local box = UI.Box(frame, SIDE + GAP, -26, MAIN, 236)

  view.box, view.heads = box, {}

  for _, one in ipairs({ { "name", "Recipe", 26, 60 }, { "can", "Can make", 214, 74, "RIGHT" }, { "cost", "Costs", 292, 66, "RIGHT" }, { "value", "Brings", 362, 66, "RIGHT" },
    { "profit", "Profit", 432, 70, "RIGHT" } }) do
    view.heads[one[1]] = UI.Sorter(box, one[3], -5, one[4], one[2], one[5], function() SortBy(one[1]) end)
  end

  UI.Hint(box, 72, -6, "The star", "|cffff8040Orange|r: gives a skill point every time.\n|cffffff00Yellow|r: nearly every time.\n|cff40c040Green|r: now and then.\n|cffa0a0a0Gray|r: never.")
  UI.Tip(view.heads.can, "Can make", "Green: with what's in your bags. In brackets: with your bank, Extended bank and Moo's Piggy Bank, too.")
  UI.Tip(view.heads.value, "Brings", "What it brings at the auction house, after the fee.")
  view.list = UI.List(box, 1, -23, MAIN - 2, 10, 21, { { 25, 188 }, { 213, 74, "RIGHT" }, { 291, 66, "RIGHT" }, { 361, 66, "RIGHT" }, { 431, 70, "RIGHT" } }, function(row, one)
    local recipe, state = one.recipe, one.state

    row.icon:SetTexture(Picture(recipe))
    row.text[1]:SetText((SKILL[recipe.kind] or UI.GREY) .. "* |r" .. Name(recipe) .. (one.have and one.have + one.stored > 0 and format("  %s%d there|r", UI.GREEN, one.have + one.stored)
      or recipe.high > 1 and format(" %sx%s|r", UI.GREY, recipe.low == recipe.high and recipe.low or recipe.low .. "-"
      .. recipe.high) or ""))
    row.text[2]:SetText(recipe.other and (recipe.who and UI.ORANGE or UI.GREY) .. Elsewhere(recipe) .. "|r" or Often(state))
    row.text[3]:SetText(state.cost and TP.Money(state.cost) or UI.GREY .. (recipe.other and "-|r" or "?|r"))
    row.text[4]:SetText(state.value and TP.Money(state.value) or UI.GREY .. "?|r")
    row.text[5]:SetText(state.profit and (state.profit >= 0 and UI.GREEN or UI.RED) .. TP.Coins(state.profit) .. "|r" or UI.GREY .. (recipe.other and "-|r" or "?|r"))
  end, function(one, which)
    view.chosen, view.picked = one, true

    if which == "RightButton" and one.recipe.other then
      TP.Tell(format("%s can make this, not this character.", Elsewhere(one.recipe)), true)
    elseif which == "RightButton" then
      TP.QueueAdd(one.recipe, 1)
      TP.Tell(format("%s in the queue.", one.recipe.name))
    end
  end)
  view.none = UI.Label(box, "GameFontHighlight", 40, -80, MAIN - 80, "CENTER")

  -- the materials of the recipe that's picked
  local need = UI.Box(frame, SIDE + GAP, -266, MAIN, 50)

  view.need = need

  for index = 1, MOST do
    local part = UI.Square(need, 8 + (index - 1) * 65, -5, 26)

    part.count = UI.Label(need, "GameFontHighlightSmall", 2 + (index - 1) * 65, -34, 64, "CENTER")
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
end

local function RefreshRecipes(there)
  local trades, all = TP.Trades(), #TP.Recipes()
  local rows, chosen = Shown(), nil

  for index, button in ipairs(view.trades) do
    local one = index > 1 and trades[index - 1] or nil
    local board = index == #trades + 2      -- below your professions

    UI.Show(button, index == 1 or one or board)
    button.board = board

    if board then
      local dailies, mine = TP.Dailies()

      button.trade = BOARD
      button.icon:SetTexture("Interface\\Icons\\INV_Scroll_03")
      button:Paint(format("Call board %s%d/%d|r", UI.GREY, mine, #dailies), trade == BOARD and "chosen")
    end

    if index == 1 then
      button.icon:SetTexture("Interface\\Icons\\INV_Misc_Book_09")
      button:Paint(format("All %s%s|r", UI.GREY, all > 0 and all or ""), trade == nil and "chosen")
    elseif one then
      button.trade = one.name
      button.icon:SetTexture("Interface\\Icons\\" .. one.icon)
      button:Paint(format("%s %s%s|r", one.title, UI.GREY, one.rank or ""), trade == one.name and "chosen")
    end
  end

  for _, one in ipairs(rows) do
    if view.picked and view.chosen and one.recipe.spell == view.chosen.recipe.spell then
      chosen = one
    end
  end

  -- what nobody has clicked follows the list
  view.chosen, view.picked = chosen or rows[1], chosen ~= nil
  view.list.selected = view.chosen
  view.list:Set(rows)

  for name, head in pairs(view.heads) do
    head:Paint(order == name)
  end

  view.none:SetText(rows[1] and "" or trade == BOARD and "Nothing fits this." or not trades[1] and "This character has no profession yet." or all == 0 and "Press \"Read my professions\". I open each of them once for a moment, and then I know "
    .. "all of your recipes." or "No recipe fits this.")

  local one = view.chosen

  for index, part in ipairs(view.parts) do
    local need = one and one.recipe.parts[index]

    UI.Show(part, need)
    part.count:SetText("")

    if need then
      local have, stored = TP.Have(need[1])
      local make = have + stored < need[2] and TP.MadeBy(need[1]) or nil
      local price, vendor = TP.MaterialCost(need[1])

      part.link, part.make = TP.Link(tostring(need[1])), make
      part.icon:SetTexture(TP.Icon(need[1]))
      part.count:SetText(format("%s%d|r/%d", have >= need[2] and UI.GREEN or have + stored >= need[2] and UI.ORANGE or UI.RED, have, need[2]))
      part.note = format("%s%s%s", stored > 0 and format("%d more in your banks. ", stored) or "", vendor and format("Vendors have it for %s. ", TP.Coins(price)) or price
        and format("One costs about %s. ", TP.Coins(price)) or "", make and "\nYou can make it: a click puts it into the queue." or "")
    end
  end

  local state = one and one.state
  local other = one and one.recipe.other

  view.bar:Write(one and one.recipe.name or "", one and (other and format("%s can make it. You have %d%s.", Elsewhere(one.recipe), one.have, one.stored > 0 and format(", and %d in your banks",
    one.stored) or "") or state.profit and format("%s after the fee for each.", state.profit >= 0 and "Brings " .. TP.Coins(state.profit) .. " more than it costs"
    or "Costs " .. TP.Coins(-state.profit) .. " more than it brings") or not one.recipe.item and "This goes onto something of yours. When it's its turn, click the item." or
    "Nobody knows yet what it costs or brings.") or "", "", one and Picture(one.recipe) or nil)
  UI.Show(view.count, one and not other)
  UI.Show(view.times, one and not other)
  -- The first thing to do here is to have the recipes read. As long as nobody has, the big button does that.
  view.reads = trades[1] and all == 0 and trade ~= BOARD or false
  UI.Show(view.read, not view.reads)

  if view.reads then
    view.bar:Write("Your recipes aren't read yet", "That takes a moment, and only the first time.", "", "Interface\\Icons\\INV_Misc_Book_11")
  end

  view.main:SetText(view.reads and view.read:GetText() or other and "Look it up" or "Add to the queue")
  UI.Enable(view.main, one or view.reads and (not TP.ReadingTrades() or TP.ReadingTrades().more))
end

-- The queue

local function BuildQueue(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.queue = frame

  local left, right = UI.Box(frame, 0, -26, 296, 264), UI.Box(frame, 304, -26, TP.WIDE - 304, 264)

  view.jobs, view.needs = left, right
  UI.Label(left, "GameFontNormalSmall", 26, -7, 200):SetText("To make")
  UI.Label(left, "GameFontNormalSmall", 214, -7, 60, "RIGHT"):SetText("How often")
  view.todo = UI.List(left, 1, -23, 294, 11, 21, { { 26, 180 }, { 176, 44, "RIGHT" } }, function(row, one)
    if not row.less then
      row.less = UI.Flat(row, 226, -3, 18, function() TP.QueueSet(row.item.recipe.spell, row.item.count - 1) end)
      row.more = UI.Flat(row, 248, -3, 18, function() TP.QueueSet(row.item.recipe.spell, row.item.count + 1) end)
      row.less:Paint("-")
      row.more:Paint("+")
    end

    row.icon:SetTexture(Picture(one.recipe))
    row.text[1]:SetText(Name(one.recipe))
    row.text[2]:SetText((one.state.can >= one.count and UI.GREEN or one.state.can > 0 and UI.ORANGE or UI.RED) .. one.count .. "|r")
  end, function(one, which)
    if which == "RightButton" then
      TP.QueueSet(one.recipe.spell, 0)
    end
  end)
  view.empty = UI.Label(left, "GameFontHighlightSmall", 30, -90, 236, "CENTER")

  for _, one in ipairs({ { "Material", 26, 130 }, { "Need", 156, 46, "RIGHT" }, { "Bags", 206, 46, "RIGHT" }, { "Banks", 256, 46, "RIGHT" }, { "Missing", 306, 52, "RIGHT" } }) do
    UI.Label(right, "GameFontNormalSmall", one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.mats = UI.List(right, 1, -23, TP.WIDE - 306, 11, 21, { { 26, 134 }, { 156, 46, "RIGHT" }, { 206, 46, "RIGHT" }, { 256, 46, "RIGHT" }, { 306, 52, "RIGHT" } }, function(row, one)
    row.icon:SetTexture(TP.Icon(one.id))
    row.text[1]:SetText(TP.Colored(one.name, select(2, TP.Thing(tostring(one.id)))))
    row.text[2]:SetText(one.need)
    row.text[3]:SetText((one.have >= one.need and UI.GREEN or "") .. one.have .. (one.have >= one.need and "|r" or ""))
    row.text[4]:SetText(one.stored > 0 and (one.get > 0 and UI.ORANGE or "") .. one.stored .. (one.get > 0 and "|r" or "") or UI.GREY .. "-|r")
    row.text[5]:SetText(one.missing > 0 and UI.RED .. one.missing .. "|r" or one.coming > 0 and UI.GREEN .. "in the mail|r" or UI.GREEN .. "0|r")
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

  view.fetch = UI.Quiet(UI.Push(frame, "Get it from my banks", 0, -294, 160, function() Told(TP.FetchForQueue()) end))
  UI.Tip(view.fetch, "Get it from my banks", "Takes what the queue needs out of your bank, the Extended bank and Moo's Piggy Bank. At any bank, or from anywhere with the Toolbelt's one. The bank "
    .. "closes again after that.")
  view.lasso = UI.Quiet(UI.Push(frame, "Lasso what's missing", 166, -294, 150, function()
    local count = TP.LassoForQueue()

    TP.Tell(count > 0 and format("Lasso is out for %s. It looks as long as this panel is open at the auction house.", TP.Plural(count, "material")) or
      "I don't know prices for these yet. Scan the auction house once.", count == 0)
  end))
  UI.Tip(view.lasso, "Lasso what's missing", TP.LASSO .. "This goes up to a fifth above what a material usually costs, until nothing is missing.")
  view.farm = UI.Quiet(UI.Push(frame, "Farm it", 322, -294, 70, function() TP.ShowReagents("queue") end))
  UI.Tip(view.farm, "Farm it", "Shows where to get what the queue needs, and tracks what you want to farm.")
  view.clear = UI.Quiet(UI.Push(frame, "Empty it", 398, -294, 70, TP.QueueClear))
  view.board = UI.Tick(frame, 472, -293, 204, "Contracts go in by themselves", TP.QueueContracts)
  UI.Tip(view.board, "Contracts go in by themselves", "As soon as you've taken a profession contract from the call board, what it wants comes into this queue, if you know the recipe.")
end

local function RefreshQueue()
  local queue, needs = TP.Queue(), TP.QueueNeeds()
  local get, missing, sum, unknown = 0, 0, 0, false
  local making, one, count = TP.Making(), TP.QueueReady()
  local waits                           -- the time until something that has all of its materials can be made again
  local way                             -- how to get something that's missing without buying it

  for _, need in ipairs(needs) do
    -- "make it out of 20 Eternal Life" is better than buying it
    local steps, from, many = nil, nil, nil

    if need.missing > 0 then
      steps, from, many = TP.WayTo(need.id, need.missing)
      way = way or steps and format("Right-click %s: you can make it out of %d %s.", need.name, many, TP.Thing(tostring(from)) or "?") or nil
    end

    get, missing = get + need.get, missing + need.missing
    sum = sum + need.missing * (need.price or 0)
    unknown = unknown or need.missing > 0 and not need.price
    need.tipTitle = need.name
    need.tip = format("%s%s", need.missing > 0 and (need.vendor and format("Vendors have it for %s each.\n\n", TP.Coins(need.price)) or need.price and format("The missing ones cost about %s.\n\n",
      TP.Coins(need.price * need.missing)) or "") or "", "Click: show it at the auction house." .. (steps and format("\nRight-click: make it out of %d %s that you have%s.", many, TP.Thing(tostring(from)) or "?", #steps > 1 and format(", in %d steps",
      #steps) or "") or need.make and need.missing > 0 and "\nRight-click: make it yourself." or ""))
  end

  for _, job in ipairs(queue) do
    local wait = TP.Cooldown(job.recipe.spell)

    job.tipTitle = job.recipe.name
    job.tip = format("%s%s%s%s", TP.Trade(job.recipe.trade).title, wait and format("\nReady again in %s", TP.Until(wait)) or "", job.from and format("\nFor the contract \"%s\"", job.from) or "",
      "\n\nRight-click: take it off the queue.")
    waits = waits or job.state.can > 0 and wait or nil
  end

  view.todo:Set(queue)
  view.mats:Set(needs)
  view.empty:SetText(queue[1] and "" or "The queue is empty. Pick a recipe and press \"Add to the queue\", or right-click it.")
  UI.Enable(view.fetch, get > 0 and not TP.Fetching() and (TP.AtBank() or TP.Owns("bank")))
  UI.Enable(view.lasso, missing > 0)
  UI.Enable(view.farm, needs[1])
  UI.Enable(view.clear, queue[1] and not making)
  view.board:SetChecked(TP.opt.trade)
  UI.Show(view.count, false)
  UI.Show(view.times, false)

  if making then
    view.bar:Write(format("Making %s", making.name), making.picks and not making.started and "Now click the item that it goes onto." or format("%d of %d done", making.made, making.all), "", nil)
    view.main:SetText("Stop")
    UI.Enable(view.main, true)
  else
    view.bar:Write(one and format("%s%s", one.recipe.name, count > 1 and " x" .. count or "") or waits and format("Ready again in %s", TP.Until(waits)) or queue[1] and "Materials are missing" or "Nothing to make", one and TP.Trade(one.recipe.trade).title
      .. (one.recipe.item and "" or ". Click the item that it goes onto.") or get > 0 and (TP.AtBank() or TP.Owns("bank")) and "Some of them are in your banks." or get > 0 and
      "Some of them are in your banks. Go to any bank." or way or missing > 0 and (sum > 0 and format("Buying them costs about %s%s.", TP.Coins(sum), unknown and " and more" or "") or "Nobody knows yet what they cost.") or "", "", one
      and Picture(one.recipe) or nil)
    view.main:SetText(TP.CraftAgain() and "Click once more" or "Craft next")
    -- reading that waits for a click of its own isn't in the way
    UI.Enable(view.main, one and (not TP.ReadingTrades() or TP.ReadingTrades().more))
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
  end)
  view.input = UI.Input(page, 336, 1, 62, 40, "Search", function(words)
    text = words
    TP.Changed()
  end)

  local x = 406

  for _, one in ipairs(FILTERS) do
    view.filters[one[1]] = UI.Flat(page, x, 0, one[3] - 28, function() only[one[1]] = not only[one[1]] end)
    view.filters[one[1]]:SetHeight(20)
    view.filters[one[1]].label:ClearAllPoints()
    view.filters[one[1]].label:SetPoint("TOPLEFT", 1, -5)
    UI.Tip(view.filters[one[1]], one[2], one[4])
    x = x + one[3] - 25
  end

  view.bar = UI.Bar(page)
  view.count = UI.Count(view.bar, TP.WIDE - 246, -14, 38, 3, function() end)
  view.count:SetText("1")
  view.times = UI.Label(view.bar, "GameFontHighlightSmall", TP.WIDE - 202, -19, 40)
  view.times:SetText("times")
  view.main = UI.Big(UI.Push(view.bar, "", TP.WIDE - 158, -8, 150, function()
    if shown == "recipes" and view.reads then
      Told(TP.ReadTrades())
    elseif shown == "recipes" then
      AddIt()
    elseif shown == "artisan" then
      TP.ArtisanNext()
    elseif shown == "reagents" then
      TP.TrackThis()
    elseif shown == "cooldowns" and not TP.Making() then
      Told(TP.MakeSlow())
    elseif TP.Making() then
      TP.StopCrafting()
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
  view.bar.note:SetWidth(shown == "artisan" and 440 or 300)
  view.bar.what:SetWidth(shown == "artisan" and 440 or 290)
  UI.Show(view.input, shown == "recipes")

  for name, button in pairs(view.filters) do
    for _, one in ipairs(FILTERS) do
      if one[1] == name then
        button:Paint(one[2], only[name] and "chosen")
      end
    end

    UI.Show(button, shown == "recipes")
  end

  view.read:SetText(job and (job.more and "Click for " .. TP.Trade(job.list[job.at].name).title or format("Reading %d of %d", min(job.at, #job.list), #job.list)) or "Read my professions")
  UI.Enable(view.read, not job or job.more)

  if shown ~= "reagents" then
    TP.HideReagents()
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

TP.Page({
  name = "crafts", title = "Professions",
  about = "The recipes of all your professions, what they need, and a queue.",
  icon = "Trade_Alchemy", place = 6.5,
  build = Build,
  refresh = Refresh,
  hide = function()
    if view.input then
      view.input:ClearFocus()
    end

    TP.QueueClosed()
  end,
  parts = function()
    local side, box = TP.ArtisanParts()
    local slow, apart = TP.CooldownParts()
    local kinds, things, places = TP.ReagentParts()

    return { read = view.reads and view.main or view.read, list = view.box, filters = { view.page, 372, 2, 304, 24 }, main = view.main, tabs = view.tabs.buttons[2], fetch = view.fetch, board = view.board,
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

  return queue > 0 and UI.GREEN .. format("%d in the queue|r", queue) or ready > 0 and UI.GREEN .. format("%d ready|r", ready) or "Recipes, queue"
end
