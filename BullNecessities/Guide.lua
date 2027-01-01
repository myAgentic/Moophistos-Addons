-- The first card: what there is, and one click to begin with any of it. It comes up once, and again with /bull help.

local _, BN = ...

local UI = BN.UI

-- What this addon says about Ebonhold's rules, here and in the settings
BN.RULES = "Automatic Echo picks are fine on Ebonhold, its own addon has an option for them, too. Bots are banned, so stay at your keyboard. Contracts and Echoes are taken at once, the rest is announced first, with a No."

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
local ask                               -- the question whether you want to take the tour
local first = false                     -- is it the very first start? Then the first card comes after that.

-- is that question on the screen at the very first start? Then nothing else happens until it's answered.
local function Greets()
  return ask ~= nil and first and ask:IsShown() and true or false
end

local function Build()
  card = UI.Popup("BullNecessitiesGuide", 520, 422)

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
  wait = UI.Tick(card, "Wait for my click before each step", 20, -366, 300, function(on) BN.opt.ask = on end)
  UI.Tip(wait, "Wait for my click before each step", "Nothing runs down any more. Each step asks, and waits for your Yes.")

  local pick = UI.Button(card, "Pick your modules", 366, -364, 134, function()
    card:Hide()
    BN.OpenPage("settings", "modules")
  end, "quiet", 20)

  UI.Tip(pick, "Pick your modules", "You don't need all of it? Each module can be switched off, and for each window you can have Ebonhold's own one instead.")
  UI.Button(card, "Close", 20, -390, 90, function() card:Hide() end, "quiet", 22)
  UI.Button(card, "Take the tour", 116, -390, 122, function() BN.TakeTour() end, "plain", 22)
  tongues = BN.LanguageChoice(card, 248, -390)
end

-- is the first card on the screen? Nothing happens by itself until it's gone.
function BN.GuideOpen()
  return card ~= nil and card:IsShown() or Greets() or BN.School.Enrolling() or false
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

-- The tour. After each login it asks whether you want to take it, until you've done that or don't want to be asked any more.

local AGAIN = 1800                      -- seconds. A new login after that asks again, but not every loading of the interface.

-- the first card, when nobody has seen it yet
local function Begin()
  if first then
    first = false
    BN.ShowGuide()
  end
end

function BN.TakeTour()
  if ask then
    ask.goes = true
    ask:Hide()
  end

  BN.CloseGuide()
  BN.Tour:Start("around")
end

-- somebody has been through all of it
function BN.Toured()
  BN.db.tour = "done"
  UI.Ask({ false, "That was the tour" }, "The next one to take is \"How builds work\": 24 short steps, and everything else hangs on it. You can also do that later, with the button \"Walkthrough\" at the top of each window.",
    "How builds work", function()
      first = false
      BN.Tour:Start("builds")
    end, "Later", nil, Begin)
end

local function BuildAsk()
  ask = UI.Popup("BullNecessitiesTour", 420, 206)
  ask:ClearAllPoints()
  ask:SetPoint("CENTER", 0, 40)
  ask.face = UI.Face(ask, 236, 0)
  ask.title = UI.Line(ask, "GameFontNormalLarge", 20, -34, 380, "CENTER")
  ask.text = UI.Label(ask, "GameFontHighlightSmall", 30, -60, 360)
  ask.text:SetJustifyH("CENTER")
  UI.Button(ask, "Take the tour", 30, -112, 174, function() BN.TakeTour() end, "main", 28)
  UI.Button(ask, "Not now", 216, -112, 174, function() ask:Hide() end, "plain", 28)
  ask.never = UI.Tick(ask, "Don't ask me again", 30, -152, 170, function(on) BN.db.tour = on and "no" or nil end)
  ask.tongues = BN.LanguageChoice(ask, 30, -174)
  ask:SetScript("OnHide", function(self)
    if not self.goes then
      Begin()
    end

    self.goes = nil
  end)
end

function BN.AskTour()
  if not ask then
    BuildAsk()
  end

  first = BN.opt.first and true or false
  BN.opt.first = false
  BN.db.touredAt = time()
  ask.title:SetText(first and "Welcome to the herd!" or "Take the tour?")
  ask.text:SetText("Moophisto shows you every module of Bull Necessities by Moophisto in its real window, one short stop each. That's about two minutes, and the cross ends it whenever you like.")
  ask.never:Set(BN.db.tour == "no")
  ask.tongues:Refresh()
  ask.face:Wear("HatRoutes")
  ask:Show()
  ask:Raise()
end

BN.Start(function()
  local loggedAt = GetTime()
  local asks = BN.db.tour == nil and time() - (BN.db.touredAt or 0) > AGAIN

  -- the question for the tour, and without that the first card. Not in a fight, in a dungeon, or while something else asks.
  BN.Every(1, function()
    if GetTime() - loggedAt <= 5 or UnitAffectingCombat("player") then
      return
    elseif BN.opt.first and not BN.School.Mode() then
      -- the very first start: bit by bit or all at once, and which modules? See Enrol.lua. Everything else comes after that, or not at all.
      if not (IsInInstance() or UI.Asking() or BN.GuideOpen() or BN.Echoes.Choice()) then
        BN.School.Enrol()
      end
    elseif asks and (BN.School.Mode() == "bit" or time() - (BN.db.touredAt or 0) <= AGAIN) then
      -- somebody who learns it bit by bit doesn't want to see all of it at once
      asks = false
    elseif asks and not (IsInInstance() or UI.Asking() or BN.GuideOpen() or BN.Tour:On() or BN.Echoes.Choice()) then
      asks = false
      BN.AskTour()
    elseif BN.opt.first and not asks then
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
