-- The ash tree as a map: all of it on one canvas, drag it, zoom it, and pick what you want next, one step after the other. The numbers on it say in which order they come, and one button buys them. It
-- opens in the place of Ebonhold's own window, see Instead.lua. The picking itself is in Chosen.lua.

local _, BN = ...

local UI, Tree = BN.UI, BN.Tree
local format, find, lower = string.format, string.find, string.lower
local max, min = math.max, math.min

local WIDE, HIGH = 900, 620
local INNER = WIDE - 28
local MAP = 452                         -- how high the map is
local MIDDLE, CLOSE = 760, 0.44         -- how far from the middle the first look goes, and how close it stays
local BULK = 10                         -- ranks of an endless one with Shift

local page = { name = "ash", label = "Ash tree", moo = 4, big = { WIDE, HIGH } }
local part = {}
local words = ""                        -- what's looked for
local drawn, fitted                     -- what's on the map, and has it been fitted into its window
local why                               -- why the last click did nothing
local found = {}                        -- node -> does it fit the words

-- the numbers that Ebonhold's tree has for the classes
local CLASS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, DEATHKNIGHT = 6, SHAMAN = 7, MAGE = 8, WARLOCK = 9, DRUID = 11 }
local MONEY = { ash = { 1, 0.78, 0.35 }, shard = { 0.45, 0.76, 1 }, essence = { 0.82, 0.5, 1 }, artisan = { 0.5, 0.9, 0.55 } }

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
  local node, bridge = button.item, Tree.Bridge()
  local rank = (Tree.Applied() or {})[node.id] or 0
  local one = BN.Call(bridge.NodeButton, node.id)
  local top = one and tonumber((BN.Call(bridge.MaxRank, node.id))) or 1
  local name, _, spell = Tree.Node(node.id, max(1, rank))
  local place = part.state and part.state.place[node.id]

  GameTooltip:SetOwner(button, "ANCHOR_RIGHT")

  if spell then
    GameTooltip:SetHyperlink("spell:" .. spell)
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

    Say(format(top > 1 and "The next rank costs %s %s." or "It costs %s %s.", BN.Number(cost), Tree.Currency(currency)), 1, 0.82, 0.4)

    if all and all ~= BN.Number(cost) .. " " .. Tree.Currency(currency) then
      Say(format("With everything in front of it: %s.", all))
    end
  end

  if place then
    Say(place[3] > place[2] and format("Number %d of what you've picked, ranks %d to %d.", place[1], place[2], place[3]) or format("Number %d of what you've picked.", place[1]), 0.5, 0.84, 1)
  end

  if node.classId then
    Say("The stars of the classes are bought in Ebonhold's own window. The button for it is below.")
  elseif rank < top then
    Say(node.infinite and format("Click: one more rank. With Shift %d more, with Ctrl as many as your ashes pay. Right-click: one less, with Shift all of them off.", BULK) or
      place and "Click: one more rank, as long as there's one. Right-click: take it off again, with all that needs it." or "Click: pick it, with everything that's still missing in front of it.")
  end

  GameTooltip:Show()
end

-- Click: pick. With the right button: off again.
local function Click(button, which)
  local node, ok = button.item, nil

  why = nil

  if which == "RightButton" then
    Tree.Unchoose(node.id, IsShiftKeyDown() and true or false)
  else
    ok, why = Tree.Choose(node.id, node.infinite and (IsControlKeyDown() and "all" or IsShiftKeyDown() and BULK) or 1)

    if ok then
      PlaySound("igMainMenuOptionCheckBoxOn")
    end
  end

  Tip(button)
  BN.Changed()
end

-- Draws all of the tree. What you have is bright, what can come next has the color of what it costs, the rest is pale, and what you've picked is white with its number.
local function Draw()
  local canvas, nodes, by = part.canvas, Tree.Nodes(), {}
  local applied, bridge = Tree.Applied() or {}, Tree.Bridge()
  local after, state = Tree.ChosenAfter(), part.state
  local class, stars = CLASS[BN.class], BN.Part("ClassTree", "Has")

  canvas:Clear()

  for _, node in ipairs(nodes) do
    if node.x and node.y and (not node.classId or node.classId == class) then
      by[node.id] = node
    end
  end

  for id, node in pairs(by) do
    for _, parent in ipairs(not node.classId and Tree.Parents(id) or {}) do
      local from = by[parent]

      if from then
        local mine = (applied[id] or 0) > 0 and (applied[parent] or 0) > 0
        local picked = not mine and state.place[id] and ((applied[parent] or 0) > 0 or state.place[parent])

        if mine then
          canvas:Line(from.x, from.y, node.x, node.y, 5, 1, 0.78, 0.38, 0.85)
        elseif picked then
          canvas:Line(from.x, from.y, node.x, node.y, 6, 1, 1, 1, 0.9)
        else
          canvas:Line(from.x, from.y, node.x, node.y, 2.5, 0.8, 0.76, 0.92, 0.22)
        end
      end
    end
  end

  for id, node in pairs(by) do
    local rank, place = applied[id] or node.classId and BN.Call(stars, id) and 1 or 0, state.place[id]
    local name, icon = Tree.Node(id, max(1, rank))
    local button = BN.Call(bridge.NodeButton, id)
    local top = button and tonumber((BN.Call(bridge.MaxRank, id))) or 1
    local color = MONEY[node.currency or "ash"] or MONEY.ash
    local next_ = rank < top and not node.classId and Tree.Allowed(bridge, id, after)
    local fits = words == "" or found[id]
    local r, g, b = color[1], color[2], color[3]

    if place then
      r, g, b = 1, 1, 1
    elseif rank == 0 and not next_ then
      r, g, b = 0.3, 0.26, 0.34
    elseif rank < top and rank == 0 then
      r, g, b = r * 0.75, g * 0.75, b * 0.75
    end

    if words ~= "" and fits then
      canvas:Dot(node.x, node.y, 92, 1, 0.95, 0.5, 0.5)
    end

    canvas:Node(node.x, node.y, node.infinite and 46 or 38, icon, r, g, b, node, not fits or rank == 0 and not place and not next_, true)

    if place then
      canvas:Badge(node.x + 21, node.y + 21, place[1] .. (place[3] > place[2] and "|cffffffff +" .. place[3] - place[2] + 1 .. "|r" or ""), place[4])
    end

    if top > 1 and (rank > 0 or place) then
      canvas:Text(node.x, node.y - 30, node.infinite and tostring(max(rank, place and place[3] or 0)) or max(rank, place and place[3] or 0) .. "/" .. top, 1, 0.92, 0.7)
    end
  end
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

local function Whole()
  part.canvas:Fit(-3900, -3900, 3900, 3900)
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

function page.build(frame)
  part.search = UI.Input(frame, 0, 0, 220, 40, "Search: a name, or what it does", function(value)
    words = lower(strtrim(value))
    drawn = nil
    BN.Changed()
  end)
  part.hits = UI.Line(frame, "GameFontHighlightSmall", 228, -6, 120)
  part.purse = UI.Line(frame, "GameFontHighlightSmall", 352, -6, INNER - 352 - 206, "RIGHT")
  part.mine = UI.Button(frame, "My part", INNER - 196, 0, 94, Mine, "quiet", 22)
  UI.Tip(part.mine, "My part", "Back to the middle, where what you have is.")
  part.whole = UI.Button(frame, "The whole tree", INNER - 98, 0, 98, Whole, "quiet", 22)

  local box = UI.Box(frame, 0, -30, INNER, MAP, 0.9, 0.5)

  part.map = box
  part.canvas = UI.Canvas(box, 1, -1, INNER - 2, MAP - 2, Tip, Click)
  part.nothing = UI.Label(box, "GameFontHighlight", 160, -200, INNER - 320, "CENTER")

  local low = -30 - MAP - 8

  part.sum = UI.Label(frame, "GameFontHighlightSmall", 2, low - 2, 400)
  part.buy = UI.Button(frame, "", INNER - 270, low, 270, Tree.BuyChosen, "main", 30)
  UI.Tip(part.buy, "Buy what I've picked", function() return Tree.No() or "In the order of the numbers, as far as your ashes go. It asks before, because what's bought can never be taken back. The rest waits." end)
  part.back = UI.Button(frame, "One back", INNER - 366, low, 90, Tree.ChosenBack, "quiet", 30)
  UI.Tip(part.back, "One back", "Takes the last number off again.")
  part.clear = UI.Button(frame, "Clear", INNER - 440, low, 68, Tree.ChosenClear, "quiet", 30)
  UI.Tip(part.clear, "Clear", "Takes all numbers off. What you've bought stays.")

  local last = low - 38

  part.all = UI.Button(frame, "Pick everything", 0, last, 118, function()
    if not Tree.ChooseAll(part.others.on) then
      why = "There's nothing left to pick."
    end

    BN.Changed()
  end, "plain", 24)
  UI.Tip(part.all, "Pick everything", "All that's still missing, always the cheapest one that can come next, from the middle to the outside. Without the stars of the classes, choices between several, and the endless ones. Nothing is "
    .. "bought by that.")
  part.others = UI.Tick(frame, "with shards, essence and souls", 126, last - 4, 206, function() end)
  part.auto = UI.Tick(frame, "Buy them for me as soon as I can pay", 340, last - 4, 246, Tree.Switch)
  UI.Tip(part.auto, "Buy them for me as soon as I can pay", "The same tick as on the page Skill tree: first the steps of your saved tree come back, then what you've picked here, in this order. You see it five seconds before, with a No.")
  part.steps = UI.Button(frame, "My saved trees", INNER - 270, last, 132, function() BN.OpenPage("tree") end, "quiet", 24)
  UI.Tip(part.steps, "My saved trees", "The page Skill tree: every step that you buy is written down, and after a prestige one click buys it back.")
  part.theirs = UI.Button(frame, "Ebonhold's window", INNER - 132, last, 132, function() BN.Switch.Theirs("ash") end, "quiet", 24)
  UI.Tip(part.theirs, "Ebonhold's window", "Its own skill tree, for the stars of your class and for choices between several.")
end

function page.show()
  Tree.Wake()
  why = nil
end

function page.refresh()
  local ready = Tree.Ready()
  local state = Tree.ChosenState()
  local bridge = Tree.Bridge()
  local count = Search()
  local mark = 0

  part.state = state
  part.nothing:SetText(ready and "" or Tree.Waking() and "Reading your skill tree..." or "Open Ebonhold's skill tree once, then I can read it. The button is below, at the right.")
  part.hits:SetText(words ~= "" and BN.Plural(count, "hit") or "")
  part.auto:Set(Tree.Buys())
  part.others:Set(part.others.on)

  for _, one in ipairs({ part.buy, part.back, part.clear }) do
    UI.Show(one, state.count > 0)
  end

  if ready then
    for id, rank in pairs(Tree.Applied() or {}) do
      mark = mark + (id % 9973 + 1) * rank
    end

    local key = format("%d:%d:%s", mark, Tree.ChosenMark(), words)

    if drawn ~= key then
      drawn = key
      Draw()
    end

    if not fitted then
      fitted = true
      Mine()
    end

    local purse = {}

    for _, currency in ipairs({ "ash", "shard", "essence", "artisan" }) do
      local have = tonumber((BN.Call(bridge.Pool, currency))) or 0

      if have > 0 or currency == "ash" then
        -- in the same color as the edges on the map
        purse[#purse + 1] = format("|cff%02x%02x%02x%s %s|r", MONEY[currency][1] * 255, MONEY[currency][2] * 255, MONEY[currency][3] * 255, BN.Number(have), BN.Tongue(Tree.Currency(currency)))
      end
    end

    part.purse:SetText(table.concat(purse, ",  "))
  else
    part.purse:SetText("")
  end

  if why then
    part.sum:SetText(UI.EMBER .. BN.Tongue(why) .. "|r")
  elseif state.count == 0 then
    part.sum:SetText("Click what you want next, one after the other. The numbers say in which order it's bought. Nothing is bought by picking.")
  else
    part.sum:SetText(BN.Speak("%s for %s.", BN.Plural(state.steps, "step"), Tree.CostText(state.cost)) .. (#state.pay < state.steps and "\n" .. (#state.pay > 0 and BN.Speak("You can pay the first %d now, the rest waits.",
      #state.pay) or BN.Tongue("You can't pay the first one yet, so all of them wait.")) or ""))
  end

  part.buy:Words(Tree.Buying() and "Buying..." or #state.pay > 0 and BN.Speak("Buy %s for %s", BN.Plural(#state.pay, "step"), Tree.CostText(state.payCost, true)) or "Not enough yet")
  part.buy:Usable(#state.pay > 0 and not Tree.Buying())
  BN.HeadLine("Drag the map, zoom with the wheel")
end

-- what a walkthrough can point at
page.parts = function() return setmetatable({ costs = part.purse, looks = { part.mine, part.whole }, pays = part.buy and part.buy:IsShown() and { part.back, part.clear, part.buy } or part.sum, picks = { part.all, part.others } },
  { __index = part }) end

BN.Page(page)
