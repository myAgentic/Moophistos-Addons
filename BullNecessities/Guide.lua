-- The first card: what there is, and one click to begin with any of it. It comes up once, and again with /bull help.

local _, BN = ...

local UI = BN.UI

-- What this addon says about Ebonhold's rules, here and in the settings
BN.RULES = "Automatic Echo picks are fine on Ebonhold, its own addon has an option for them, too. Bots are banned, so stay at your keyboard. Everything is announced first, with a No."

-- his picture (see UI.Moo), name, what it does, its button (words, or a function that gives them), what the button does, what it does at level 80
local LEVEL = { 2, "Moovelong", "The way from level 1 to 80, one step at a time, with the best contracts for up to 400% more ashes.", function()
  return BN.Level.StartWord() end, function() BN.Level.Begin() end, "Fills the contract bonus to 400%, then the Violet Hold, then your offering." }
local ROUTES = { 1, "Moo's Routes", "Farms the call board: Moophisto leads from one contract to the next, and each is taken again until its tally is full.",
  "Start the route", function() BN.Routes.Begin() end }
local TOMES = { 3, "By the Tomes", "Pick a build. I take its Echoes for you when you level up, and check your talents, affixes, stats and armor.", "Show builds", function()
  BN.OpenPage("tomes") end }
local TREE = { 4, "Skill tree", "Remembers the order in which you build it. After a prestige one click buys it again.", "Show the tree",
  function() BN.OpenPage("tree") end }

local card, wait, tongues
local rows = {}

local function Build()
  card = UI.Popup("BullNecessitiesGuide", 520, 408)

  -- below the pointer, because it talks about it
  card:ClearAllPoints()
  card:SetPoint("CENTER", 0, -44)
  card.face = UI.Face(card, 260, 118)
  UI.Line(card, "GameFontNormalLarge", 20, -16, 330):SetText(BN.TITLE .. (BN.BETA and UI.EMBER .. "  " .. BN.BETA .. "|r" or ""))
  UI.Line(card, "GameFontHighlightSmall", 20, -36, 330):SetText("All-in-one for Project Ebonhold, American made. Pick one to begin:")

  local cross = UI.Button(card, "", 488, -10, 22, function() card:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 3, -3, 16, 16, "OVERLAY")

  for index = 1, 4 do
    local row = UI.Box(card, 20, -62 - (index - 1) * 58, 480, 52, 0.8, 0.3)

    row.name = UI.Line(row, "GameFontHighlight", 52, -7, 300)
    row.text = UI.Label(row, "GameFontHighlightSmall", 52, -23, 312)
    row.text:SetTextColor(0.75, 0.7, 0.77)
    row.text:SetHeight(26)
    row.go = UI.Button(row, "", 374, -14, 98, function()
      card:Hide()
      row.one[5]()
    end, index == 1 and "main" or "plain", 24)
    row.moos = {}
    rows[index] = row
  end

  local rest = UI.Label(card, "GameFontHighlightSmall", 20, -296, 480)

  rest:SetText("A click on Moophisto or on the bull at the minimap opens the window with everything else." .. (BN.BETA and
    " This is a beta: \"Ideas or bugs?\" in there tells Moophisto what goes wrong." or ""))

  local note = UI.Label(card, "GameFontHighlightSmall", 20, -326, 480)

  note:SetText(BN.RULES)
  note:SetTextColor(0.75, 0.7, 0.77)
  wait = UI.Tick(card, "Wait for my click before each step", 20, -352, 300, function(on) BN.opt.ask = on end)
  UI.Tip(wait, "Wait for my click before each step", "Nothing runs down any more. Each step asks, and waits for your Yes.")
  UI.Button(card, "Close", 20, -376, 100, function() card:Hide() end, "quiet", 22)
  UI.Button(card, "Settings", 126, -376, 100, function()
    card:Hide()
    BN.OpenPage("settings")
  end, "quiet", 22)
  tongues = BN.LanguageChoice(card, 248, -376)
end

-- is the first card on the screen? Nothing happens by itself until it's gone.
function BN.GuideOpen()
  return card ~= nil and card:IsShown() and true or false
end

-- something else has begun, so nobody needs it any more
function BN.CloseGuide()
  if card then
    card:Hide()
  end
end

function BN.ShowGuide()
  if not card then
    Build()
  end

  local top = UnitLevel("player") >= 80

  for index, one in ipairs(top and { ROUTES, LEVEL, TOMES, TREE } or { LEVEL, ROUTES, TOMES, TREE }) do
    local row = rows[index]

    row.one = one

    for place, moo in pairs(row.moos) do
      UI.Show(moo, place == one[1])
    end

    if not row.moos[one[1]] then
      row.moos[one[1]] = UI.Moo(row, one[1], 6, -6, 40)
    end

    row.name:SetText(one[2])
    row.text:SetText(top and one[6] or one[3])
    row.go:Words(type(one[4]) == "function" and one[4]() or one[4])
  end

  wait:Set(BN.opt.ask)
  tongues:Refresh()
  BN.opt.first = false
  card.face:Wear(top and "HatRoutes" or "HatLevel")
  card:Show()
  card:Raise()
end

BN.Start(function()
  local loggedAt = GetTime()

  -- the first time it comes up by itself, but not in the middle of a fight
  BN.Every(1, function()
    if BN.opt.first and GetTime() - loggedAt > 5 and not UnitAffectingCombat("player") then
      BN.ShowGuide()
    end
  end)
  BN.After(9, function()
    if BN.opt.first == false and not BN.opt.strip then
      BN.Say("The pointer is hidden. A right-click on the bull at the minimap or /bull show brings it back.")
    end
  end)
  BN.After(7, function()
    if not BN.Loaded() then
      BN.Say("I can't find Ebonhold's own addon, ProjectEbonhold. Without it I don't know the call board, the contracts, your Echoes and your skill tree.")
    end
  end)
end)
