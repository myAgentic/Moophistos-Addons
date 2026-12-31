-- The skill tree. It opens the way that everybody knows from Ebonhold's own window: the same map, the same colors and the same clicks, drawn in AshMap.lua. The other tabs are the simple way: whole
-- branches with one end each, where a click on an end picks everything that's still missing up to there, so nobody has to look for a spot that he has missed. Ashes and shards, Soul Essence
-- and Artisan Souls each have a map of their own, the Endless ones are a list, and "Max all" buys as much as one can pay. It opens in the place of Ebonhold's own window, see Instead.lua. The
-- picking itself is in Chosen.lua, and the branches in Limbs.lua.

local _, BN = ...

local UI, Tree = BN.UI, BN.Tree
local format, find, lower = string.format, string.find, string.lower
local max, min = math.max, math.min

local WIDE, HIGH = 900, 620
local INNER = WIDE - 28
local TOP, MAP = 56, 426                -- where the map begins, and how high it is
local SIDE = 300                        -- how wide the lists at its right are
local MIDDLE, CLOSE = 640, 0.5          -- how far from the middle the first look goes, and how close it stays
local BULK = 10                         -- ranks of an endless one with Shift

local TABS = {
  { "web", "The tree", 84, "The tree as you know it from Ebonhold's own window: the same places, the same colors and the same clicks." },
  { "soul", "Ashes and shards", 122, "Everything for Soul Ashes and Soul Shards. A click on the end of a branch picks all that's missing on it." },
  { "essence", "Soul Essence", 96, "Everything for Soul Essence. That comes from a prestige, and it's kept apart from your ashes." },
  { "artisan", "Artisan Souls", 96, "Everything for Artisan Souls: gathering and crafting." },
  { "endless", "Endless", 74, "The ones that never end, for whatever is left over." },
}

local page = { name = "ash", label = "Skill tree", moo = 4, big = { WIDE, HIGH } }
local part = {}
local tab                               -- which of the maps shows
local words = ""                        -- what's looked for
local drawn                             -- what's on the map
local looks = {}                        -- tab -> where one was on its map
local shown                             -- the tab that the map was last drawn for
local why                               -- why the last click did nothing
local found = {}                        -- node -> does it fit the words

-- the numbers that Ebonhold's tree has for the classes
local CLASS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
local MONEY = Tree.MONEY

-- Everything that a node says: its name and what it does. That's read once for each.
local texts = {}

local function TextOf(node)
  if not texts[node.id] then
    local name, _, spell = Tree.Node(node.id, 1)

    texts[node.id] = lower(name .. " " .. (spell and BN.SpellText(spell) or ""))
  end

  return texts[node.id]
end

local function Tip(button)
  if button.item.limb or button.item.well or button.item.hub then
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")

    if button.item.limb then
      UI.LimbTip(GameTooltip, button.item)
    elseif button.item.well then
      BN.AshMap.WellTip(GameTooltip, button.item.well)
    else
      GameTooltip:SetText(BN.Tongue("The stars of your class"), 1, 0.82, 0.4)
      GameTooltip:AddLine(BN.Tongue("They're bought in Ebonhold's own window. A click opens it."), 0.85, 0.8, 0.88, 1)
    end

    GameTooltip:Show()

    return
  end

  local node, bridge = button.item, Tree.Bridge()
  local rank = (Tree.Applied() or {})[node.id] or 0
  local one = BN.Call(bridge.NodeButton, node.id)
  local top = one and tonumber((BN.Call(bridge.MaxRank, node.id))) or 1
  local name, _, spell = Tree.Node(node.id, max(1, rank))
  local place = part.state and part.state.place[node.id]

  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")

  if spell then
    GameTooltip:SetHyperlink("spell:" .. spell)
    BN.TipNumbers(GameTooltip)
  else
    GameTooltip:SetText(name, 1, 0.82, 0.4)
  end

  local function Say(text, r, g, b)
    GameTooltip:AddLine(BN.Tongue(text), r or 0.85, g or 0.8, b or 0.88, 1)
  end

  if node.infinite then
    Say(format("Endless, rank %d", rank), 1, 0.7, 0.28)
  elseif top > 1 then
    Say(format("Rank %d of %d", rank, top), 1, 0.7, 0.28)
  end

  if rank >= top then
    Say("You have it.", 0.56, 0.88, 0.63)
  elseif one then
    local cost, currency = tonumber((BN.Call(bridge.Cost, one, rank + 1))) or 0, BN.Call(bridge.Currency, one) or "ash"
    local all = Tree.PriceOf(node.id)

    Say(format(top > 1 and "The next rank costs %s %s." or "It costs %s %s.", BN.Number(cost), Tree.Currency(currency, cost)), 1, 0.82, 0.4)

    if all and all ~= BN.Number(cost) .. " " .. Tree.Currency(currency, cost) then
      Say(format("With everything in front of it: %s.", all))
    end
  end

  if place then
    Say(place[3] > place[2] and format("Number %d of what you've picked, ranks %d to %d.", place[1], place[2], place[3]) or format("Number %d of what you've picked.", place[1]), 0.5, 0.84, 1)
  end

  if node.classId then
    Say("The stars of the classes are bought in Ebonhold's own window. The button for it is below.")
  elseif rank < top then
    Say(place and "Click: one more rank. Right-click: one back, with Shift all of it, with what needs it." or "Click: take it, with everything that's still missing in front of it.")

    if node.infinite or top > 1 then
      Say(format("With Shift %d ranks, with Ctrl as many as you can pay.", BULK))
      Say("The calculator at the top says what any number of ranks costs.")
    end
  end

  GameTooltip:Show()
end

-- A click on a whole branch, or on a part of one: all of it, or off again when it's picked already.
local function Pick(ids, state, which)
  local ok

  why = nil

  if state.left == 0 then
    why = "You have all of it."
  elseif which == "RightButton" or state.picked >= state.left then
    Tree.UnchooseSet(ids)
  else
    ok, why = Tree.ChooseSet(ids)

    if ok then
      PlaySound("igMainMenuOptionCheckBoxOn")
    end
  end

  BN.Changed()
end

-- Click: pick. With the right button: off again.
local function Click(button, which)
  local node, ok = button.item, nil

  if node.well then
    return
  elseif node.hub then
    BN.Switch.Theirs("ash")

    return
  end

  if node.limb then
    part.side.limb = node.limb
    Pick(node.limb.nodes, node, which)
    Tip(button)

    return
  end

  why = nil
  BN.CalcFor(node.id)

  if which == "RightButton" then
    Tree.Unchoose(node.id, IsShiftKeyDown() and true or false)
  else
    ok, why = Tree.Choose(node.id, IsControlKeyDown() and "all" or IsShiftKeyDown() and BULK or 1)

    if ok then
      PlaySound("igMainMenuOptionCheckBoxOn")
    end
  end

  Tip(button)
  BN.Changed()
end

-- the branch under the mouse lights up
local function Glow(limb)
  local canvas, inside = part.canvas, {}

  canvas:Unglow()

  for _, id in ipairs(limb and limb.nodes or {}) do
    inside[id] = true
  end

  for id in pairs(inside) do
    local _, _, _, node = Tree.Node(id, 1)

    for _, parent in ipairs(Tree.Parents(id)) do
      local _, _, _, from = Tree.Node(parent, 1)

      if inside[parent] and from and node then
        canvas:Glow(from.x, from.y, node.x, node.y, 30, 1, 0.9, 0.6, 0.55)
      end
    end
  end
end

-- how a node looks: the color of its edge, and whether it's pale
local function Look(rank, top, next_, place, color)
  if place then
    return 1, 1, 1, false
  elseif rank > 0 then
    return color[1], color[2], color[3], false
  elseif next_ then
    return color[1] * 0.75, color[2] * 0.75, color[3] * 0.75, false
  end

  return 0.3, 0.26, 0.34, true
end

-- where the branches of a kind lie, with room for the round pictures at their ends
local function Extent(kind)
  local left, right, low, high = 1e9, -1e9, 1e9, -1e9

  for _, limb in ipairs(Tree.Limbs(kind) or {}) do
    for _, id in ipairs(limb.nodes) do
      local node = select(4, Tree.Node(id, 1))

      left, right, low, high = min(left, node.x), max(right, node.x), min(low, node.y), max(high, node.y)
    end
  end

  if left > right then
    return -500, -500, 500, 500
  end

  local rim = (high - low) * 0.055

  return left - rim, low - rim * 1.7, right + rim, high + rim
end

-- Draws the branches of one kind, with a round picture at each end. Its rim says it all: green is done, white is picked, gold is something that can be paid right now.
local function DrawLimbs(kind)
  local canvas, inside = part.canvas, {}
  local applied, bridge = Tree.Applied() or {}, Tree.Bridge()
  local after, place = Tree.ChosenAfter(), part.state.place

  canvas:Clear()

  for _, limb in ipairs(Tree.Limbs(kind) or {}) do
    for _, id in ipairs(limb.nodes) do
      inside[id] = select(4, Tree.Node(id, 1))
    end
  end

  for id, node in pairs(inside) do
    for _, parent in ipairs(Tree.Parents(id)) do
      local from = inside[parent]

      if from then
        if (applied[id] or 0) > 0 and (applied[parent] or 0) > 0 then
          canvas:Line(from.x, from.y, node.x, node.y, 13, 1, 0.78, 0.38, 0.9)
        elseif place[id] and ((applied[parent] or 0) > 0 or place[parent]) then
          canvas:Line(from.x, from.y, node.x, node.y, 13, 1, 1, 1, 0.95)
        else
          canvas:Line(from.x, from.y, node.x, node.y, 9, 0.8, 0.76, 0.92, 0.3)
        end
      end
    end

    local rank, top = applied[id] or 0, tonumber((BN.Call(bridge.MaxRank, id))) or 1
    local _, icon = Tree.Node(id, max(1, rank))
    local r, g, b, pale = Look(rank, top, rank < top and Tree.Allowed(bridge, id, after), place[id], MONEY[node.currency or "ash"] or MONEY.ash)

    if words ~= "" and found[id] then
      canvas:Dot(node.x, node.y, 130, 1, 0.95, 0.5, 0.6)
    end

    canvas:Node(node.x, node.y, 54, icon, r, g, b, node, pale)
  end

  for _, one in ipairs(Tree.LimbStates(kind)) do
    local parts = Tree.LimbParts(one.limb)
    local r, g, b = 0.42, 0.37, 0.5

    if one.left == 0 then
      r, g, b = 0.36, 0.72, 0.42
    elseif one.picked >= one.left then
      r, g, b = 1, 1, 1
    elseif one.now then
      r, g, b = 0.98, 0.72, 0.24
    end

    canvas:Cap(one.limb.x, one.limb.y, parts[1] and parts[1].icon, r, g, b, one, one.left > 0 and one.have .. "/" .. one.all or nil, one.left == 0)
  end

  canvas:Spread(canvas:Far(Extent(kind)))
end

local function Search()
  found = {}

  local count, first = 0, nil

  for _, node in ipairs(words ~= "" and Tree.Nodes() or {}) do
    if node.x and not node.classId and find(TextOf(node), words, 1, true) then
      found[node.id], count, first = true, count + 1, first or node
    end
  end

  return count
end

-- all of what's on the map
local function Whole()
  if tab == "web" then
    part.canvas:Fit(-3900, -3900, 3900, 3900)
  else
    local left, low, right, high = Extent(tab)

    part.canvas:Fit(left, low, right, high, 0.05)
  end
end

-- the first look: what you have already, or the middle, close enough to see the pictures
local function Mine()
  local left, right, low, high = 1e9, -1e9, 1e9, -1e9

  for _, node in ipairs(Tree.Nodes()) do
    if ((Tree.Applied() or {})[node.id] or 0) > 0 and not node.classId and not node.infinite and node.x then
      left, right, low, high = min(left, node.x), max(right, node.x), min(low, node.y), max(high, node.y)
    end
  end

  if left > right or right - left < MIDDLE then
    left, right, low, high = -MIDDLE, MIDDLE, min(low, -MIDDLE * 0.5), max(high, MIDDLE * 0.5)
  end

  part.canvas:Fit(left - 90, low - 90, right + 90, high + 90, CLOSE)
end

-- another map: where one was on the old one stays for the next time
local function Go(name)
  if shown and shown ~= "endless" then
    looks[shown] = { part.canvas:Zoom() }
  end

  tab, why = name, nil
end

local BOUGHT = "In the order in which you've picked them, as far as your money goes. It asks before, because what's bought can never be taken back. The rest waits."

function page.build(frame)
  tab = BN.opt.ashtab == "soul" and "soul" or "web"
  part.tabs = UI.Choice(frame, 0, 0, TABS, function() return tab end, function(value)
    Go(value)

    -- the page opens with the map that one likes better
    if value ~= "endless" then
      BN.opt.ashtab = value == "web" and "web" or "soul"
    end

    BN.Changed()
  end, 22, true)
  part.purse = UI.Line(frame, "GameFontHighlightSmall", 512, -6, INNER - 512, "RIGHT")
  part.search = UI.Input(frame, 0, -28, 220, 40, "Search: a name, or what it does", function(value)
    words = lower(strtrim(value))
    drawn = nil
    BN.Changed()
  end)
  part.hits = UI.Line(frame, "GameFontHighlightSmall", 228, -34, 120)
  part.note = UI.Line(frame, "GameFontHighlightSmall", 2, -34, INNER - 104)
  part.mine = UI.Button(frame, "My part", INNER - 196, -28, 94, Mine, "quiet", 22)
  UI.Tip(part.mine, "My part", "Back to the middle, where what you have is.")
  part.whole = UI.Button(frame, "The whole tree", INNER - 98, -28, 98, Whole, "quiet", 22)
  part.calc = UI.Button(frame, "Calculator", 0, -28, 92, function()
    if BN.CalcOpen() then
      BN.CalcParts():Hide()
    else
      BN.ShowCalc()
    end
  end, "plain", 22)
  UI.Tip(part.calc, "Calculator", "What any number of ranks costs, like ten more of Endless Harvest, and how many Soul Shards that takes before you prestige.")

  local box = UI.Box(frame, 0, -TOP, INNER, MAP, 0.9, 0.5)

  part.map = box
  part.canvas = UI.Canvas(box, 1, -1, INNER - 2, MAP - 2, Tip, Click)
  part.nothing = UI.Label(box, "GameFontHighlight", 60, -190, INNER - SIDE - 128, "CENTER")
  part.side = UI.Limbs(frame, INNER - SIDE, -TOP, SIDE, Glow, Pick)
  part.endless = UI.Endless(frame, 0, -TOP, INNER, function(reason)
    why = reason
    BN.Changed()
  end)

  local low = -TOP - MAP - 8

  part.sum = UI.Label(frame, "GameFontHighlightSmall", 2, low - 2, 400)
  part.max = UI.Button(frame, "Max all", INNER - 130, low, 130, function() Tree.BuyMax(tab) end, "main", 30)
  UI.Tip(part.max, "Max all", function() return Tree.No() or "Buys as much as you can pay right now: first what you've picked, then always the cheapest one. It shows what that is and asks before." end)
  part.some = UI.Button(frame, "", INNER - 130 - 6 - 230, low, 230, Tree.BuyChosen, "plain", 30)
  UI.Tip(part.some, "Buy what I've picked", function() return Tree.No() or BOUGHT end)
  part.none = UI.Button(frame, "Clear", INNER - 130 - 6 - 230 - 6 - 62, low, 62, Tree.ChosenClear, "quiet", 30)
  UI.Tip(part.none, "Clear", "Takes everything off that you've picked. What you've bought stays.")
  part.buy = UI.Button(frame, "", INNER - 270, low, 270, Tree.BuyChosen, "main", 30)
  UI.Tip(part.buy, "Buy what I've picked", function() return Tree.No() or BOUGHT end)
  -- the same names as in Ebonhold's window
  part.apply = UI.Button(frame, "Apply Changes", INNER - 134, low, 134, Tree.BuyChosen, "main", 30)
  UI.Tip(part.apply, "Apply Changes", function() return Tree.No() or BOUGHT end)
  part.clear = UI.Button(frame, "Revert Changes", INNER - 264, low, 124, Tree.ChosenClear, "quiet", 30)
  UI.Tip(part.clear, "Revert Changes", "Takes everything off that you've picked. What you've bought stays.")
  part.pools = BN.AshMap.Bar(frame, 0, low)

  local last = low - 38

  -- all: also what costs shards, essence and souls, only on the whole tree
  local function Everything(all)
    local ids = {}

    for _, limb in ipairs(tab ~= "web" and Tree.Limbs(tab) or {}) do
      for _, id in ipairs(limb.nodes) do
        ids[#ids + 1] = id
      end
    end

    why = nil

    if tab == "web" and not Tree.ChooseAll(all) or tab ~= "web" and not Tree.ChooseSet(ids) then
      why = "There's nothing left to pick."
    end

    BN.Changed()
  end

  part.all = UI.Button(frame, "Pick everything", 0, last, 118, function(self)
    if tab == "web" then
      UI.Menu(self, { { "ash", "What costs Soul Ashes" }, { "all", "Shards, essence and souls, too" } }, nil, 210)
    else
      Everything()
    end
  end, "plain", 24)

  function part.all.set(what)
    Everything(what == "all")
  end

  UI.Tip(part.all, "Pick everything", "All that's still missing, always the cheapest one that can come next, from the middle to the outside. Without the stars of the classes, choices between several, and the endless ones. Nothing is "
    .. "bought by that.")
  part.last = last - 4
  part.auto = UI.Tick(frame, "Buy them for me as soon as I can pay", 132, last - 4, 246, Tree.Switch)
  UI.Tip(part.auto, "Buy them for me as soon as I can pay", "The same tick as under \"My saved trees\": first the steps of your saved tree come back, then what you've picked here, in this order. You see it five seconds before, with a No.")
  part.steps = UI.Button(frame, "My saved trees", INNER - 270, last, 132, function() BN.OpenPage("tree") end, "quiet", 24)
  UI.Tip(part.steps, "My saved trees", "Every step that you buy is written down, and after a prestige one click buys it back. It's also where you share your tree, or take over one of others.")
  part.theirs = UI.Button(frame, "Ebonhold's window", INNER - 132, last, 132, function() BN.Switch.Theirs("ash") end, "quiet", 24)
  UI.Tip(part.theirs, "Ebonhold's window", "Its own skill tree, for the stars of your class and for choices between several.")
end

-- more: which of the maps
function page.show(more)
  Tree.Wake()
  why = nil

  for _, one in ipairs(TABS) do
    if more == one[1] then
      Go(more)
    end
  end
end

-- the line below the map when nothing is picked
local function Hint()
  if tab == "web" then
    return "Green can be taken right now, gold is yours. Nothing is bought before you apply it."
  elseif tab == "endless" then
    return "Click how many ranks you want, then buy them. These never end, so they're for whatever is left over."
  end

  local plan = Tree.MaxPlan(tab)

  if plan.missing == 0 then
    return "You have all of it. What's left over can go into the Endless ones."
  elseif plan.steps[1] then
    return format("%d of the %s that you don't have yet can be paid right now, for %s.", #plan.steps, BN.Plural(plan.missing, "step"), Tree.CostText(plan.cost))
  elseif next(plan.next) then
    return format("%s to go. The next one costs %s.", BN.Plural(plan.missing, "step"), Tree.CostText(plan.next))
  end

  return format("%s to go, behind steps that cost something else. Click the end of a branch, and those are picked, too.", BN.Plural(plan.missing, "step"))
end

function page.refresh()
  local ready = Tree.Ready()
  local state = Tree.ChosenState()
  local bridge = Tree.Bridge()
  local count = Search()
  local web, endless = tab == "web", tab == "endless"
  local simple = not web and not endless

  part.state = state
  part.tabs:Refresh()
  part.nothing:SetText(ready and "" or Tree.Waking() and "Reading your skill tree..." or "Open Ebonhold's skill tree once, then I can read it. The button is below, at the right.")
  UI.Show(part.purse, not web)
  part.hits:SetText(words ~= "" and not endless and BN.Plural(count, "hit") or "")
  part.auto:Set(Tree.Buys())

  for _, one in ipairs({ part.apply, part.clear, part.pools }) do
    UI.Show(one, web)
  end

  for _, one in ipairs({ part.some, part.none }) do
    UI.Show(one, simple and state.count > 0)
  end

  UI.Show(part.buy, endless and state.count > 0)
  UI.Show(part.max, simple)
  UI.Show(part.side, simple)
  UI.Show(part.endless, endless)
  UI.Show(part.map, not endless)
  UI.Show(part.mine, web)
  UI.Show(part.all, not endless)
  UI.Show(part.search, not endless)
  UI.Show(part.whole, not endless)
  part.calc:ClearAllPoints()
  part.calc:SetPoint("TOPLEFT", INNER - (web and 292 or endless and 92 or 194), -28)
  part.auto:ClearAllPoints()
  part.auto:SetPoint("TOPLEFT", endless and 0 or 132, part.last)
  part.sum:ClearAllPoints()
  part.sum:SetPoint("TOPLEFT", web and 342 or 2, part.last + 40)
  part.sum:SetWidth(web and 260 or 400)
  part.note:SetText(endless and "The ones for your class open with level 90 in its class tree, and all of them after the last milestone of Soul Ashes." or "")
  part.map:SetWidth(simple and INNER - SIDE - 8 or INNER)
  part.canvas:Wide(simple and INNER - SIDE - 10 or INNER - 2)

  if endless then
    part.endless:Refresh()              -- also without the tree, then it's empty
  end

  if ready then
    if endless then
      shown = tab
    else
      local key = format("%s:%.1f:%s", tab, Tree.Mark(), words)

      if drawn ~= key then
        drawn = key

        if web then
          part.canvas:Paper(unpack(BN.AshMap.BACK))
        else
          part.canvas:Paper(nil)
        end

        if web then
          BN.AshMap.Draw(part.canvas, state, words ~= "" and found or nil, CLASS[BN.class])
        else
          DrawLimbs(tab)
        end
      end

      if shown ~= tab then
        shown = tab

        if looks[tab] then
          part.canvas:Look(unpack(looks[tab]))
        elseif web then
          Mine()
        else
          Whole()
        end
      end
    end

    local purse = {}

    for _, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
      local have = tonumber((BN.Call(bridge.Pool, currency))) or 0

      if have > 0 or currency == "ash" then
        -- in the same color as the edges on the map
        purse[#purse + 1] = format("|cff%02x%02x%02x%s %s|r", MONEY[currency][1] * 255, MONEY[currency][2] * 255, MONEY[currency][3] * 255, BN.Number(have), BN.Tongue(Tree.Currency(currency, have)))
      end
    end

    part.purse:SetText(table.concat(purse, ",  "))
  else
    part.purse:SetText("")
  end

  if simple then
    part.side:Set(tab, words ~= "" and function(limb)
      for _, id in ipairs(limb.nodes) do
        if found[id] then
          return true
        end
      end
    end or nil)
    part.max:Usable(ready and Tree.MaxPlan(tab).steps[1] and not Tree.Buying())
  end

  if why then
    part.sum:SetText(UI.EMBER .. BN.Tongue(why) .. "|r")
  elseif state.count == 0 then
    part.sum:SetText(ready and Hint() or "")
  else
    part.sum:SetText(BN.Speak("%s for %s.", BN.Tongue(BN.Plural(state.steps, "step")), BN.Tongue(Tree.CostText(state.cost))) .. (#state.pay < state.steps and "\n" .. (#state.pay > 0 and BN.Speak("You can pay the first %d now, the rest waits.",
      #state.pay) or BN.Tongue("You can't pay the first one yet, so all of them wait.")) or ""))
  end

  if web then
    part.pools:Refresh()
    part.apply:Usable(#state.pay > 0 and not Tree.Buying())
    part.apply:Words(Tree.Buying() and "Buying..." or "Apply Changes")
    part.clear:Usable(state.count > 0)
  end

  for _, one in ipairs({ part.buy, part.some }) do
    one:Words(Tree.Buying() and "Buying..." or #state.pay > 0 and BN.Speak("Buy %s for %s", BN.Tongue(BN.Plural(#state.pay, "step")), BN.Tongue(Tree.CostText(state.payCost, true))) or "Not enough yet")
    one:Usable(#state.pay > 0 and not Tree.Buying())
  end

  BN.HeadLine(simple and "Click the end of a branch: that picks everything that's missing on it" or web and "Drag the map, zoom with the wheel" or "")
end

-- what a walkthrough can point at
page.parts = function()
  return setmetatable({ costs = part.purse, looks = { part.mine, part.whole }, pays = part.buy and part.buy:IsShown() and part.buy or part.apply and part.apply:IsShown() and { part.clear, part.apply } or part.some and part.some:IsShown() and { part.none,
    part.some } or part.sum, picks = part.all, limbs = part.side and part.side.list, pieces = part.side and part.side.parts }, { __index = part })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return tab
end

BN.Page(page)
