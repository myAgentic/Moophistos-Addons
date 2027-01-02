-- The window of the Echo picker, see Picker.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Echoes, Picker, Swap, Skin = BN.UI, BN.Echoes, BN.Picker, BN.Swap, MooSkin
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local WIDE = 330
local CARD, CARDS = 38, 4
local TAKE = 104                        -- the room for a name on the button that takes it
local HEAD = 34
local TABLE = HEAD + 80                -- where the cards begin
local LACK = 8                          -- so many of what's missing, as small pictures

local window
local hidden                            -- you've closed it, so it stays away until the next choice
local seen                              -- the choice that it has come up for
local MODES = { { "auto", "Picks for me", 88, "Every choice is made for you, at once, by the list of the build that you follow." },
  { "show", "Shows the best", 94, "You choose. This window and the cards themselves say which one is best, and why." },
  { "own", "I pick", 74, "You make your own build. Nothing is picked or rolled for you, every card tells you about itself, and what you take is written down." },
  { "off", "Off", 49, "Nothing is taken and nothing is marked." } }

function Picker.Shown()
  return window ~= nil and window:IsVisible() and true or false
end

function Picker.Window()
  return window
end

-- what a right-click on a card offers
local function More(row)
  local one, build = row.one, BN.Build()
  local group = one and Echoes.Group(one.card.spellId)
  local _, banishes, freezes = Echoes.Tools()
  local list = {}

  if not group or not build then
    return
  end

  if not BN.HasEcho(build, group) then
    list[#list + 1] = { "want", "Put it on my list" }
  end

  if not one.never then
    list[#list + 1] = { "never", "I never want this one" }
  end

  if banishes > 0 then
    list[#list + 1] = { "banish", BN.Speak("Banish it (%d left)", banishes) }
  end

  if freezes > 0 then
    list[#list + 1] = { "freeze", BN.Speak("Freeze it (%d left)", freezes) }
  end

  function row.set(what)
    if what == "want" then
      BN.WantEcho(build, group, 0, 0)
    elseif what == "never" then
      BN.NeverEcho(build, group)
    elseif what == "banish" then
      BN.Guard.Banish(one.index)
    else
      Echoes.ByHand(what, one.index)
    end

    BN.Changed()
  end

  UI.Menu(row, list, nil, 150)
end

-- a golden line around what's picked or best, and a quiet one around the others
local function Ring(edge, on)
  for _, line in ipairs(edge) do
    Skin.Fill(line, on and "gold" or "line", on and 1 or nil)
  end
end

local function Card(parent, index)
  local row = CreateFrame("Button", nil, parent)

  row:SetPoint("TOPLEFT", 8, -(index - 1) * (CARD + 2))
  row:SetWidth(WIDE - 16)
  row:SetHeight(CARD)
  row.back = Skin.Fill(UI.Soft(row, nil, 6), "card")
  row.edge = UI.Edge(row, 0.35)
  row.icon = UI.Icon(row, 4, -4, CARD - 8)
  row.name = UI.Line(row, "GameFontHighlight", CARD + 4, -5, WIDE - CARD - 116)
  row.why = UI.Line(row, "GameFontHighlightSmall", CARD + 4, -21, WIDE - CARD - 116)
  Skin.Ink(row.why, "soft")
  -- how good it is as a word, for those who can't tell the colors apart
  row.kind = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", WIDE - 114, -21, 92, "RIGHT"), "soft")
  row.word = UI.Line(row, "GameFontNormal", WIDE - 114, -5, 92, "RIGHT")

  Skin.Fill(UI.Soft(row, "HIGHLIGHT", 6), "veil")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      More(self)
    elseif self.one then
      Echoes.ByHand("take", self.one.index)
    end
  end)
  row:SetScript("OnEnter", function(self)
    if self.one then
      UI.SpellTip(self, self.one.card.spellId, "Click: take it. Right-click: banish it, freeze it, or put it on a list.")
    end
  end)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesPicker", UIParent)
  window:Hide()
  window:SetWidth(WIDE)
  window:SetHeight(400)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  UI.Sizable(window, "picker")
  -- next to the cards, and on the screen also when that's a narrow one
  UI.Place(window, "picker", min(430, floor(UIParent:GetWidth() / 2 - WIDE / 2 - 10)), 40)
  window:SetClampedToScreen(true)
  UI.Drag(window, "picker")
  Skin.Fill(UI.Soft(window, nil, 8), "ground")
  UI.Edge(window, 0.9)
  UI.Moo(window, 3, 7, -6, 24)
  UI.Line(window, "GameFontNormalLarge", 38, -10, WIDE - 80):SetText("Echo picker")
  window.close = UI.Button(window, "", WIDE - 28, -8, 20, function()
    hidden = true
    window:Hide()
  end, "quiet", 20)
  UI.Art(window.close, "Cross", 3, -3, 14, 14, "OVERLAY")
  window.modes = UI.Choice(window, 8, -HEAD, MODES, Picker.Mode, Picker.SetMode, 21)
  window.build = UI.Line(window, "GameFontHighlight", 8, -HEAD - 30, WIDE - 96)
  window.other = UI.Button(window, "Builds", WIDE - 78, -HEAD - 27, 70, function() BN.OpenPage("tomes") end, "quiet", 20)
  window.bar = UI.Meter(window, 8, -HEAD - 50, WIDE - 16)

  -- the table
  window.table = CreateFrame("Frame", nil, window)
  window.table:SetPoint("TOPLEFT", 0, -TABLE)
  window.table:SetWidth(WIDE)
  window.table:SetHeight(CARDS * (CARD + 2) + 28)
  window.cards = {}

  for index = 1, CARDS do
    window.cards[index] = Card(window.table, index)
  end

  window.best = UI.Button(window.table, "", 8, 0, 152, function() Echoes.DoBest() end, "main", 24)
  window.roll = UI.Button(window.table, "", 166, 0, 156, function() Echoes.ByHand("reroll") end, "plain", 24)
  window.none = UI.Label(window, "GameFontHighlightSmall", 8, -TABLE - 4, WIDE - 16)
  Skin.Ink(window.none, "soft")

  -- what's below it moves with the number of cards
  window.low = CreateFrame("Frame", nil, window)
  window.low:SetWidth(WIDE)
  window.low:SetHeight(120)
  UI.Line(window.low, "GameFontNormal", 8, 0, WIDE - 16):SetText("Still missing")
  window.lacks = {}

  for index = 1, LACK do
    local one = CreateFrame("Button", nil, window.low)

    one:SetPoint("TOPLEFT", 8 + (index - 1) * 39, -20)
    one:SetWidth(34)
    one:SetHeight(34)
    one.icon = UI.Icon(one, 1, -1, 32)
    one.back = Skin.Fill(one:CreateTexture(nil, "OVERLAY"), "card")
    one.back:SetPoint("BOTTOMLEFT", 1, 1)
    one.back:SetPoint("BOTTOMRIGHT", -1, 1)
    one.back:SetHeight(12)

    local top = CreateFrame("Frame", nil, one)

    top:SetAllPoints()
    one.count = UI.Line(top, "GameFontHighlightSmall", 0, -22, 34, "CENTER")
    one.edge = UI.Edge(one, 0.4)
    one:SetScript("OnClick", function(self) Picker.Aim(self.one.wish.g) end)
    one:SetScript("OnEnter", function(self)
      local lack = self.one
      local all = (lack.wish.n or 0) == 0 and BN.Speak("You have %d, and your build takes all it can get.", lack.have) .. "\n" or ""

      UI.SpellTip(self, lack.echo.ids[lack.echo.best], all .. BN.Tongue(lack.can and "Click: the hunt looks for this one." or "It can't come yet: its tome isn't learned, or your level is too low."))
    end)
    one:SetScript("OnLeave", function() GameTooltip:Hide() end)
    window.lacks[index] = one
  end

  window.more = UI.Line(window.low, "GameFontHighlightSmall", 8, -60, WIDE - 16)
  Skin.Ink(window.more, "soft")
  UI.Line(window.low, "GameFontNormal", 8, -82, 150):SetText("Hunt with orbs")
  window.lasso = UI.Button(window.low, "Hunt just one Echo", 8, -178, WIDE - 16, function() BN.ShowLasso() end, "quiet", 22)
  UI.Tip(window.lasso, "Echo Lasso", "Are you after one single Echo? Put it on the rope: it's caught as soon as it comes up, or orbs hunt for exactly that one. It doesn't have to be in your build.")
  window.orbs = UI.Line(window.low, "GameFontHighlightSmall", 162, -84, WIDE - 170, "RIGHT")
  window.aim = UI.Line(window.low, "GameFontHighlightSmall", 8, -102, WIDE - 16)
  UI.Line(window.low, "GameFontHighlightSmall", 8, -125, 66):SetText("At most")
  window.most = UI.Input(window.low, 72, -121, 44, 3, "", function(text)
    local number = tonumber(text)

    if number then
      Picker.Most(number)
    end
  end)
  window.stay = BN.Guard.Stay(window.low, 124, -125, WIDE - 124 - 58)
  window.hunt = UI.Button(window.low, "", 8, -150, WIDE - 16, Picker.Hunt, "main", 24)
  window.space = UI.Tick(window.low, "The space bar takes the best one", 8, -208, WIDE - 16, function(on) BN.opt.pickspace = on end)
  UI.Tip(window.space, "The space bar takes the best one", "Only while you choose yourself, with cards on the table, and never during a fight.")
  window.theirs = UI.Button(window.low, "Take over my lists from EchoPicker", 8, -232, WIDE - 16, function()
    Picker.TakeOver()
    BN.db.tookOver = true
  end, "plain", 22)
end

local function Refresh()
  -- while you make your own build another window is there for that, see ViewMyOwn.lua
  if BN.MyOwn.On() then
    if window then
      window.came = nil
      window:Hide()
    end

    return
  end

  local build, cards = BN.Build(), Echoes.Choice()
  local list, plan = nil, nil

  if cards and build then
    list, plan = Echoes.Verdicts(cards, build)
  end

  local mine = cards and (Picker.Mode() == "show" or plan and plan.yours and Picker.Mode() == "auto") and true or false

  -- it comes up by itself when a choice is yours
  if mine and BN.opt.pickerwin and not hidden and seen ~= cards then
    seen = cards

    if not window then
      Build()
    end

    window.came = true
    window:Show()
  elseif not cards and window and window.came then
    -- and goes again when it has come by itself
    window.came, seen, hidden = nil, nil, nil
    window:Hide()
  elseif not cards then
    hidden = nil
  end

  if not Picker.Shown() then
    return
  end

  window.modes:Refresh()
  BN.Verbatim(window.build, build and build.name or BN.Tongue("You don't follow a build yet"))

  local progress = build and Echoes.Progress(build)

  window.bar:Set(progress and progress.want > 0 and progress.have / progress.want or 0, progress and BN.Speak("%d of %d", progress.have, progress.want) or "", "Echoes")

  -- the cards
  local count = list and min(CARDS, #list) or 0
  local best

  for index, row in ipairs(window.cards) do
    local one = list and list[index]

    row.one = one
    UI.Show(row, one)

    if one then
      local word, why, r, g, b = Picker.Words(one)

      best = one.best and GetSpellInfo(one.card.spellId) or best

      row.icon:SetTexture(select(3, GetSpellInfo(one.card.spellId)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.name:SetText(Echoes.Color(GetSpellInfo(one.card.spellId) or "?", one.card.quality))
      row.why:SetText(why or "")
      row.kind:SetText(BN.QUALITY[one.card.quality or 0] or "")
      row.word:SetText(word)
      row.word:SetTextColor(r, g, b)

      Ring(row.edge, one.best)
      Skin.Fill(row.back, one.best and "gold" or "card", one.best and 0.14 or 1)
    end
  end

  local rolls = (Echoes.Tools())
  local act = plan and plan.act

  UI.Show(window.table, list)
  UI.Show(window.none, not list)
  window.none:SetText(not build and "Pick a build in By the Tomes and follow it. Then every choice is judged by it." or "Nothing to choose right now. The next choice comes with a level or an orb.")

  if list then
    local y = -count * (CARD + 2) - 3

    window.best:SetPoint("TOPLEFT", 8, y)
    window.roll:SetPoint("TOPLEFT", 166, y)
    UI.Show(window.best, act ~= "ask")
    window.best:Words(act == "take" and BN.Speak("Take %s", BN.AffixShort(best or "", TAKE)) or act == "reroll" and "Roll again: better" or act == "orb" and "Roll again with an orb" or act == "banish" and "Banish it: better" or act == "freeze" and "Freeze it: better" or
      act == "draw" and "Three others: better" or "")
    window.roll:Words(BN.Speak("Roll again (%d left)", rolls))
    window.roll:Usable(rolls > 0 and not Echoes.OrbOffer())
  end

  local high = TABLE + (list and count * (CARD + 2) + 34 or 34)

  window.low:SetPoint("TOPLEFT", 0, -high)

  -- what's missing
  local missing = Picker.Missing(build)
  local aims = Picker.Aims()

  for index, one in ipairs(window.lacks) do
    local lack = missing[index]

    one.one = lack
    UI.Show(one, lack)

    if lack then
      one.icon:SetTexture(lack.echo.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
      one.icon:SetVertexColor(lack.can and 1 or 0.45, lack.can and 1 or 0.45, lack.can and 1 or 0.45)
      one.count:SetText((lack.wish.n or 0) > 0 and format("%d/%d", lack.have, lack.asked) or lack.have)

      Ring(one.edge, aims[lack.wish.g])
    end
  end

  window.more:SetText(not build and "" or not missing[1] and "Nothing. Your build is complete." or #missing > LACK and BN.Speak("and %d more", #missing - LACK) or "Click one to hunt only for it.")

  local run = Swap.On() and Swap.State()
  local idle = not run and build and missing[1] and Swap.Idle(build)

  -- without "50 stay": the box for it is right below, and there's no room for more
  window.orbs:SetText(Echoes.OrbWords())
  window.aim:SetText(run and BN.Speak("%s spent, %d for your build so far", BN.Tongue(BN.Plural(run.used, "orb")), #run.got) or idle or BN.Speak("Looks for: %s", BN.Tongue((Picker.AimWords(build)))))
  window.hunt:Words(run and "Stop the hunt" or "Start the hunt")
  -- with cards on the table the golden button is the one for them
  window.hunt:Look(list and act ~= "ask" and "plain" or "main")
  window.hunt:Usable(run and true or build and missing[1] and not idle)

  if not window.most:HasFocus() and window.most:GetText() ~= tostring(Picker.Most()) then
    window.most:Write(tostring(Picker.Most()))
  end

  window.space:Set(BN.opt.pickspace)

  local theirs = not BN.db.tookOver and type(_G.EchoPickerDB) == "table"

  UI.Show(window.theirs, theirs)
  window:SetHeight(high + (theirs and 262 or 236))
end

-- /bull picker, and the buttons for it
function Picker.Open(on)
  if BN.MyOwn.On() then
    BN.MyOwn.Open(on)
    return
  elseif on == nil then
    on = not Picker.Shown()
  end

  if on and not window then
    Build()
  end

  if window then
    hidden, window.came = not on or nil, nil
    UI.Show(window, on)
  end

  BN.Changed()
end

BN.Start(function()
  BN.View(Refresh)
  BN.Every(0.5, function()
    if Picker.Shown() or Echoes.Choice() then
      BN.Changed()
    end
  end)
end)
