-- My saved trees, behind the skill tree itself (PageAsh.lua), which is what the door opens: the ways that you've gone, how far you are on one, and what comes next. A click on a saved tree only shows it. To follow it is
-- a button of its own, because what's bought can never be taken back.

local _, BN = ...

local UI, Tree, Skin = BN.UI, BN.Tree, MooSkin
local floor, format = math.floor, string.format

local SIDE, MAIN = 206, 436
local LEFT = 116                        -- how wide the left one of two buttons is
local ROWS, HIGH = 9, 22

local page = { name = "tree", title = "Skill tree", head = "My saved trees", first = "ash", plain = "what your ashes buy", moo = 4, hat = "HatTree", tip =
  "The tree that your ashes buy, like in Ebonhold's own window. It also remembers in which order you've built it, and buys it back after a prestige." }

local part = {}
local picked                            -- a saved tree that you're looking at, nil for the one that you follow

page.running = Tree.Buys

local function Shown()
  -- it can be deleted, on another character, too
  if picked and not Tree.PathById(picked.id) then
    picked = nil
  end

  return picked or Tree.Path()
end

local function Import()
  UI.CodeBox("Paste a skill tree", "A code of this addon (BULLT1), or a link of the Skill Tree Builder on project-ebonhold.com.", nil, "Take it", function(text)
    local read, why = Tree.Read(text)

    if not read then
      UI.CodeWarn(why or "I can't find a skill tree in that. It has to begin with BULLT1, or be a link of the Skill Tree Builder.")
      return false
    end

    picked = Tree.AddPath(read.name, read.steps)
  end)
end

function page.build(frame)
  local side = UI.Box(frame, 0, 0, SIDE, 254)

  part.sideTitle = UI.Line(side, "GameFontHighlightSmall", 8, -5, SIDE - 16)
  part.sideTitle:SetText("Saved trees")
  Skin.Ink(part.sideTitle, "soft")
  part.paths = UI.List(side, 1, -20, SIDE - 2, 10, 23, function(row)
    row.dot = UI.Art(row, "Dot", 7, -7, 9, 9, "OVERLAY")
    row.name = UI.Line(row, "GameFontHighlightSmall", 22, -6, 120)
    row.count = UI.Line(row, "GameFontHighlightSmall", 142, -6, 52, "RIGHT")
    Skin.Ink(row.count, "soft")
  end, function(row, item)
    local on = item.path == Tree.Path()

    BN.Verbatim(row.name, UI.WHITE .. item.path.name .. "|r")
    row.count:SetText(BN.Plural(#item.path.steps, "step"))
    -- a full dot for the one that you follow, a ring for the others
    row.dot:SetTexture(BN.ART .. (on and "Dot" or "Ring"))
    Skin.Fill(row.dot, on and "gold" or "faint")
    item.tipTitle, item.tip = item.path.name, on and "You follow this one." or "Click to look at it. Nothing is bought by that."
  end, function(item) picked = item.path end)
  part.reset = UI.Button(frame, "Prestige", LEFT + 4, -262, SIDE - LEFT - 4, function() BN.OpenPage("prestige") end, "quiet", 24)
  UI.Tip(part.reset, "Prestige", "How far you are, what it brings, and what's worth doing before.")
  part.keep = UI.Button(frame, "Save my tree", 0, -290, LEFT, function()
    local path, why, before = Tree.FromNow()

    if path then
      picked = nil
      Tree.Follow(path)
      BN.Say(before and "It's saved already, as \"%s\"." or "Saved as \"%s\".", path.name)
    else
      BN.Say(why)
    end
  end, "plain", 24)
  UI.Tip(part.keep, "Save my tree", "Saves the skill tree that you have right now. Nobody can know in which order you've built it so far, so the cheap steps near the middle come first. "
    .. "From then on every step that you apply is added by itself, in your order.")
  part.import = UI.Button(frame, "Paste a code", LEFT + 4, -290, SIDE - LEFT - 4, Import, "quiet", 24)
  UI.Tip(part.import, "Paste a code or a link", "A code of this addon (BULLT1), or a link of the Skill Tree Builder on project-ebonhold.com.")
  part.chart = UI.Button(frame, "Open the map", 0, -262, LEFT, function() BN.OpenPage("ash") end, "plain", 24)
  UI.Tip(part.chart, "Open the map", "The whole skill tree on one map. Pick there what you want next, one after the other, and buy it in that order.")

  local card = UI.Box(frame, SIDE + 10, 0, MAIN, 70, 0.85, 0.55)

  part.name = UI.Line(card, "GameFontNormalLarge", 12, -10, MAIN - 214)
  part.rename = UI.Button(card, "Rename", MAIN - 199, -9, 69, function()
    local path = Shown()

    UI.CodeBox("A new name for this tree", "Up to 28 letters.", path.name, "Save", function(text)
      local name = BN.Clean(text, 28)

      if name == "" then
        return false
      end

      path.name = name
      BN.Changed()
    end)
  end, "quiet", 20)
  part.copy = UI.Button(card, "Share", MAIN - 128, -9, 57, function()
    local path = Shown()

    UI.CodeBox("Share " .. path.name, nil, nil, nil, nil, { { "With its order", "For players with Bull Necessities by Moophisto: every step, in your order. Copy it with Ctrl+C. It's pasted on this page.",
      Tree.Code(path) }, { "For all", "A link to the Skill Tree Builder on project-ebonhold.com, for everybody with a browser. It doesn't know the order.", Tree.Link(path) } })
  end, "quiet", 20)
  part.drop = UI.Button(card, "Delete", MAIN - 69, -9, 57, function()
    local path = Shown()

    UI.Ask("Delete this saved tree?", format("%s with %s is gone for good. Your skill tree itself stays as it is.", path.name, BN.Plural(#path.steps, "step")), "Delete it",
      function() Tree.DropPath(path) end, "Keep it", true)
  end, "quiet", 20)
  part.done = UI.Line(card, "GameFontHighlightSmall", 12, -36, MAIN - 84)
  Skin.Ink(part.done, "soft")
  part.share = UI.Line(card, "GameFontHighlightSmall", MAIN - 72, -36, 60, "RIGHT")
  part.bar = UI.Bar(card, 12, -54, MAIN - 24, 6)

  local box = UI.Box(frame, SIDE + 10, -78, MAIN, ROWS * HIGH + 20)

  part.nextTitle = UI.Line(box, "GameFontHighlightSmall", 8, -5, MAIN - 200)
  Skin.Ink(part.nextTitle, "ink")
  part.purse = UI.Line(box, "GameFontHighlightSmall", MAIN - 196, -5, 176, "RIGHT")
  Skin.Ink(part.purse, "soft")
  part.list = UI.List(box, 1, -19, MAIN - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -3, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 30, -5, 230)
    row.cost = UI.Line(row, "GameFontHighlightSmall", 264, -5, 150, "RIGHT")
    row.tick = UI.Art(row, "Tick", 402, -5, 12, 12, "OVERLAY")
  end, function(row, item)
    row.icon:SetTexture(item.icon)
    row.name:SetText((item.ready and UI.WHITE or UI.GREY) .. item.name .. (item.rank > 1 and ", rank " .. item.rank or "") .. "|r")
    -- bright is what you can pay, and what's done has a check
    row.cost:SetText(item.cost)
    Skin.Ink(row.cost, item.bought and "good" or item.ready and "ink" or "faint")
    row.cost:SetWidth(item.bought and 134 or 150)
    UI.Show(row.tick, item.bought)
  end)

  -- What comes after your own steps. As long as there's nothing: the one skill that everybody with a contract bonus should have.
  local ward = UI.Box(frame, SIDE + 10, -304, MAIN, 24, 0.85, 0.4)

  part.ward = ward
  ward.icon = UI.Icon(ward, 4, -3, 18)
  ward.text = UI.Line(ward, "GameFontHighlightSmall", 28, -7, MAIN - 204)
  ward.goals = UI.Button(ward, "Goals", MAIN - 64, -2, 62, function() BN.ShowGoals() end, "plain", 20)
  UI.Tip(ward.goals, "Goals", "Pick what you want next in your skill tree, one after the other. I buy it when your own steps are there, with everything that's in front of it.")
  ward.add = UI.Button(ward, "Add it to my tree", MAIN - 174, -2, 108, function()
    if Tree.Goals()[1] then
      Tree.Unwant(Tree.Goals()[1])
      return
    elseif BN.Ward.Planned() then
      BN.Ward.Unplan()
      return
    end

    local ok, why = BN.Ward.Plan()

    if not ok then
      BN.Say(why)
    end
  end, "plain", 20)
  UI.Tip(ward.add, function() return (Tree.Node(Tree.Goals()[1] or BN.Ward.NODE)) end, function()
    local cost = BN.Ward.Price()

    if Tree.Goals()[1] then
      return "It comes after all of your own steps, also after those that you add later. Buying your tree back never waits for it."
    end

    return BN.Ward.WHY .. (cost and format("\n\nIt costs %s, with everything that's in front of it.", cost) or "") ..
      "\n\nIt comes after all of your own steps, also after those that you add later. Buying your tree back never waits for it."
  end)
  part.full = UI.Tick(frame, "Fill it when I'm back at level 1", SIDE + 10, -354, 212, BN.Regrow.Switch)
  UI.Tip(part.full, "Fill it when I'm back at level 1", BN.Regrow.TIP)
  part.auto = UI.Tick(frame, "Buy the next steps for me", SIDE + 10, -334, 212, Tree.Switch)
  UI.Tip(part.auto, "Buy the next steps for me", "Whenever your ashes are enough it buys the next steps, in your order. You see it five seconds before, with a No. The skill tree belongs to "
    .. "your whole account, so this counts for all of your characters on this realm.")
  -- one button for the one thing that comes next: to open the tree, to follow the one that you're looking at, or to buy
  part.buy = UI.Button(frame, "", SIDE + 230, -336, 216, function() part.act() end, "main", 30)
  UI.Tip(part.buy, function() return part.tip and part.tip[1] end, function() return part.tip and part.tip[2] end)
  part.none = UI.Label(box, "GameFontHighlight", 30, -50, MAIN - 60, "CENTER")
  part.rival = UI.Label(frame, "GameFontHighlightSmall", 2, -320, SIDE)
end

-- Nothing is saved yet, so there's only one thing to do
local function First()
  local some = Tree.StepsNow()

  some = some and #some > 0
  part.none:SetText(Tree.Waking() and "Reading your skill tree..." or not Tree.Ready() and
    "Open your skill tree once, then I can read it. I write down every step that you buy, and after a prestige you get it back with one click." or part.paths.items[1] and "You don't follow a saved tree yet.\nClick one at the left to look at it, or build your skill tree like always: I write down every step."
    or "You pay for the skill tree with ashes, and a prestige empties it. I write down every step that you buy, and after a prestige you get it back with one click.")
  part.nextTitle:SetText("")
  part.purse:SetText("")
  part.list:Set({}, "")
  part.keep:Look(some and "main" or "plain")
  part.act = function() BN.OpenPage("ash") end
  part.tip = { "Open the skill tree", "The whole tree on one map. Pick and buy there what you like, I write it down." }
  part.buy:Look(some and "plain" or "main")
  part.buy:Words("Open the skill tree")
  part.buy:Usable(true)
end

function page.refresh()
  local path = Shown()
  local mine = path ~= nil and path == Tree.Path()
  local plan = Tree.Plan(path)
  local paths = {}

  part.paths.selected = nil

  for _, one in ipairs(Tree.Paths()) do
    paths[#paths + 1] = { path = one }

    if one == path then
      part.paths.selected = paths[#paths]
    end
  end

  part.paths:Set(paths, "None yet.")
  part.keep:Look("plain")
  UI.Show(part.bar, path)
  UI.Show(part.done, path)
  UI.Show(part.share, path and plan and plan.all > 0)
  UI.Show(part.auto, mine)

  for _, name in ipairs({ "rename", "copy", "drop" }) do
    UI.Show(part[name], path)
  end

  local goals = mine and Tree.Goals() or {}
  local first = goals[1]
  local planned, price = BN.Ward.Planned(), first and Tree.PriceOf(first, true) or not first and BN.Ward.Price(true) or nil
  local ward = part.ward

  price = price and BN.Tongue(price)
  UI.Show(ward, mine or not path)
  -- with one goal, or with the first version's Last Resort in the steps, one click takes it off again
  UI.Show(ward.add, #goals == 1 or not first and not BN.Ward.Known())
  ward.add:Words((first or planned) and "Take it off" or "Add it to my tree")
  ward.goals:Words(#goals > 1 and BN.Speak("%d goals", #goals) or "Goals")

  if first or planned then
    local name, icon = Tree.Node(first or BN.Ward.NODE)

    ward.icon:SetTexture(icon)
    ward.text:SetText(BN.Speak(#goals > 1 and "First: %s" or "After your own steps: %s", UI.WHITE .. name .. "|r") .. (price and ", " .. price or ""))
  elseif BN.Ward.Known() then
    ward.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
    ward.text:SetText("What do you want after your own steps?")
  else
    ward.icon:SetTexture(BN.Ward.Icon())
    ward.text:SetText(UI.WHITE .. "Last Resort|r" .. (price and format(" (%s)", price) or "") .. " saves your bonus")
  end

  if path then
    BN.Verbatim(part.name, path.name)
  else
    part.name:SetText("No saved tree yet")
  end

  part.auto:Set(Tree.Buys())
  part.full:Set(BN.Regrow.On())

  if not path then
    First()
    BN.HeadLine("")
    return
  end

  part.none:SetText("")

  local list = {}

  if plan then
    for _, step in ipairs(plan.steps) do
      local name, icon, spell = Tree.Node(step[1], step[2])

      list[#list + 1] = { name = name, icon = icon, spell = spell, rank = step[2], cost = BN.Number(step[3]) .. " " .. Tree.Currency(step[4], step[3]), ready = mine }
    end

    for _, step in ipairs(plan.later) do
      local name, icon, spell = Tree.Node(step[1], step[2])
      local short = plan.next and plan.next[1] == step[1] and plan.next[2] == step[2] and plan.next.short or 0

      list[#list + 1] = { name = name, icon = icon, spell = spell, rank = step[2], cost = step.locked and "locked, see your skill tree" or step.stuck and "needs a step before it" or
        BN.Number(step[3]) .. " " .. Tree.Currency(step[4], step[3]), tip = step.stuck and "The step that leads to it isn't in this saved tree. Buy that one in Ebonhold's skill tree first." or
        short > 0 and format("%s more %s needed", BN.Number(short), Tree.Currency(step[4], short)) or nil }
    end

    -- and what's there already, so that you see what you get back after a prestige
    for _, step in ipairs(plan.bought) do
      local name, icon, spell = Tree.Node(step[1], step[2])

      list[#list + 1] = { name = name, icon = icon, spell = spell, rank = step[2], cost = "bought", bought = true }
    end

    part.bar:Set(plan.all > 0 and plan.done / plan.all or 0)
    Skin.Fill(part.bar.full, plan.all > 0 and plan.done >= plan.all and "good" or "faint")
    part.share:SetText(format("%d%%", plan.all > 0 and floor(plan.done / plan.all * 100) or 0))
    part.done:SetText(format("%d of %d steps%s", plan.done, plan.all, plan.missing > 0 and format(", %d don't exist any more",
      plan.missing) or ""))
  else
    part.bar:Set(0)
    part.done:SetText(Tree.Waking() and "Reading your skill tree..." or "Open your skill tree once, then I know how far you are")
  end

  local purse = Tree.Purse()

  part.purse:SetText(purse and format("You have %s ashes", BN.Number(purse)) or "")
  part.list:Set(list, "")

  -- another one than yours: this only shows it
  if not mine then
    part.nextTitle:SetText("What's in it")
    part.act = function()
      Tree.Follow(path)
      picked = nil
      BN.Changed()
    end
    part.tip = { "Follow this tree", "From then on its next steps are the ones to buy. Nothing is bought by this click." }
    part.buy:Look("main")
    part.buy:Usable(true)
    part.buy:Words("Follow this tree")
    part.rival:SetText("")
    BN.HeadLine("")
    return
  end

  local count, cost, wish = Tree.Offer()

  -- what's in the way of the next one stands above the list, and the button keeps its name
  local wait = count == 0 and plan and (plan.next and plan.next.short > 0 and format("%s more %s needed", BN.Short(plan.next.short), Tree.Currency(plan.next[4], plan.next.short)) or not plan.next and
    #plan.later > 0 and plan.later[1].stuck and "A step before it is missing") or nil

  part.nextTitle:SetText(count > 0 and format("You can buy %s now", BN.Plural(count, "step")) or plan and plan.done >= plan.all and "Complete. New steps are added as you buy them." or wait or "What comes next")
  part.act = Tree.AskBuy
  part.tip = { wish and BN.Speak("Buy toward %s", (Tree.Node(wish))) or "Buy what I can pay", Tree.No() or wait or "Buys the next steps of your saved tree, in your order, as far as your ashes go. They can never be taken back." }
  part.buy:Look("main")
  part.buy:Usable(count > 0 and not Tree.Buying())
  part.buy:Words(Tree.Buying() and "Buying..." or count > 0 and "Buy for " .. cost or "Buy what I can pay")
  part.rival:SetText((Tree.Buys() or BN.Regrow.On()) and BN.Rival("tree") and UI.EMBER ..
    "Another addon adds nodes by itself, too. The pointer asks which one stays.|r" or "")
  BN.HeadLine("I remember every step")
end

page.show = Tree.Wake

-- what a walkthrough can point at
page.parts = function()
  return part
end

BN.Page(page)
