-- The first day at Moo School: three questions at the very first start. How well does somebody know Ebonhold, what does he like to do, and how does he want to learn it? The answers say which modules are there at
-- first and what gets explained, see School.lua. It's there again with /bull new, and with a button on the page Moo School.

local _, BN = ...

local UI, School = BN.UI, BN.School
local format = string.format

local WIDE, HIGH = 540, 424
local CARD, SPACE = 72, 8               -- how high one of the big answers is, and the room below it
local TOP = 104

local QUESTIONS = {
  { title = "How well do you know Ebonhold?", text = "Three short questions, then I know how to help you." },
  { title = "What do you like to do?", text = "Pick as many as you like. That's what I bring you first." },
  { title = "How should I explain it to you?", text = "You can change your mind at any time, on the page Moo School." },
}

-- his picture, the answer, what it means
local KNOWS = {
  { 2, "I'm new here", "New to World of Warcraft, or it's been a long time. I also explain things like talents and the auction house.", "new" },
  { 13, "I know WoW, but not Ebonhold", "I only explain what's different here. That's quite a lot.", "game" },
  { 19, "I know my way around", "No lessons. You get all modules right away.", "all" },
}

local WAYS = {
  { 24, "Bit by bit", "Only a few things on your screen at first. A small card explains each new one when you run into it, and brings the module for it.", "bit" },
  { 9, "Everything right away", "All modules, and the whole guide to read through: each part of the game, in the right order.", "all" },
  { 12, "I'll find out myself", "All modules and no cards. The guide is there when you want to look something up.", "off" },
}

local window
local step, knows, likes = 1, nil, {}

local function Answer(parent, x, y, width, high, onClick)
  local card = UI.Button(parent, "", x, y, width, onClick, "plain", high)

  card.moo = UI.Moo(card, 1, 9, -(high - 48) / 2, 48)
  card.name = UI.Line(card, "GameFontNormal", 68, -12, width - 98)
  card.words = UI.Label(card, "GameFontHighlightSmall", 68, -30, width - 80)
  card.words:SetTextColor(0.8, 0.75, 0.82)
  card.mark = UI.Art(card, "Tick", width - 28, -8, 20, 20, "OVERLAY")
  card.mark:Hide()

  function card:Set(moo, name, words)
    UI.MooAt(self.moo, moo)
    self.name:SetText(name)
    self.words:SetText(words)
  end

  return card
end

local function Finish(mode)
  local first = BN.opt.first
  local before = UnitLevel("player") > 2

  -- the answer first, so that closing the window isn't taken for one
  School.Begin(mode, knows == "new", likes)
  window:Hide()

  if mode == "off" then
    if first then
      -- the way it has always been: the tour, and then the first card
      BN.AskTour()
    end

    return
  end

  BN.opt.first = false
  -- not another question right after these. The one for the tour comes with the next login, unless he learns it bit by bit.
  BN.db.touredAt = time()

  if mode == "all" then
    BN.OpenPage("school", School.LESSONS[1].key)
  elseif before then
    local _, _, open = School.Count()

    if open > 0 then
      BN.Card.Hello(open)
    end
  end
end

local function Paint()
  local one = QUESTIONS[step]

  window.title:SetText(one.title)
  window.text:SetText(one.text)
  window.at:SetText(BN.Speak("%d of %d", step, #QUESTIONS))

  for index, card in ipairs(window.big) do
    local answer = step == 1 and KNOWS[index] or step == 3 and WAYS[index]

    UI.Show(card, answer)

    if answer then
      card:Set(answer[1], answer[2], answer[3])
    end
  end

  local some = 0

  for _ in pairs(likes) do
    some = some + 1
  end

  for index, card in ipairs(window.small) do
    local like = BN.LIKES[index]
    -- the last one stands for all of the others
    local on = like and likes[like[1]] or not like and some == #BN.LIKES

    UI.Show(card, step == 2)
    UI.Show(card.mark, on)
    card:Look(on and "on" or "plain")
  end

  UI.Show(window.back, step > 1)
  UI.Show(window.go, step == 2)
  window.go:Usable(some > 0)
end

local function Build()
  window = UI.Popup("BullNecessitiesEnrol", WIDE, HIGH)
  window:ClearAllPoints()
  window:SetPoint("CENTER", 0, -20)
  window.face = UI.Face(window, WIDE / 2, 0)
  window.title = UI.Line(window, "GameFontNormalLarge", 20, -44, WIDE - 40, "CENTER")
  window.text = UI.Line(window, "GameFontHighlight", 20, -68, WIDE - 40, "CENTER")
  window.text:SetTextColor(0.8, 0.75, 0.82)
  window.at = UI.Line(window, "GameFontHighlightSmall", WIDE - 110, -16, 70, "RIGHT")
  window.at:SetTextColor(0.66, 0.6, 0.68)

  local cross = UI.Button(window, "", WIDE - 32, -10, 22, function() window:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 3, -3, 16, 16, "OVERLAY")
  window.big, window.small = {}, {}

  for index = 1, 3 do
    window.big[index] = Answer(window, 30, -TOP - (index - 1) * (CARD + SPACE), WIDE - 60, CARD, function()
      if step == 3 then
        Finish(WAYS[index][4])
      elseif KNOWS[index][4] == "all" then
        knows = "all"
        Finish("off")
      else
        knows, step = KNOWS[index][4], 2
        Paint()
      end
    end)
  end

  local half = (WIDE - 60 - SPACE) / 2

  for index, like in ipairs(BN.LIKES) do
    local card = Answer(window, 30 + (index - 1) % 2 * (half + SPACE), -TOP - math.floor((index - 1) / 2) * (CARD + SPACE), half, CARD, function()
      likes[like[1]] = not likes[like[1]] or nil
      Paint()
    end)

    card:Set(like[4], like[2], like[3])
    window.small[index] = card
  end

  local all = Answer(window, 30 + half + SPACE, -TOP - 2 * (CARD + SPACE), half, CARD, function()
    local on = not window.small[#BN.LIKES + 1].mark:IsShown()

    for _, like in ipairs(BN.LIKES) do
      likes[like[1]] = on or nil
    end

    Paint()
  end)

  all:Set(23, "A bit of everything", "I want to see what there is.")
  window.small[#BN.LIKES + 1] = all

  window.back = UI.Button(window, "Back", 30, -HIGH + 74, 100, function()
    step = step - 1
    Paint()
  end, "plain", 28)
  window.go = UI.Button(window, "Next", WIDE - 230, -HIGH + 74, 200, function()
    step = 3
    Paint()
  end, "main", 28)
  window.tongues = BN.LanguageChoice(window, (WIDE - 252) / 2, -HIGH + 36)
  window:SetScript("OnHide", function()
    -- closed without an answer: nothing changes, and /bull new brings it back
    if not School.Mode() and BN.opt.first then
      School.Begin("off")
      BN.AskTour()
    end
  end)
end

function School.Enrol()
  if not window then
    Build()
  end

  step, knows, likes = 1, nil, {}
  window.tongues:Refresh()
  window.face:Wear("HatSchool")
  Paint()
  window:Show()
  window:Raise()
end

-- is it on the screen? Then nothing else happens by itself.
function School.Enrolling()
  return window ~= nil and window:IsShown() and true or false
end

function School.Window()
  return window, format("%d", step)
end
