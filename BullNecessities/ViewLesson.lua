-- The small card of Moo School: what somebody has just run into, in a few sentences, and the module that comes with it. It comes one at a time, never in a fight, and it waits at the left side of the screen until
-- it's clicked. Nobody has to do anything about it: after a while it goes away by itself, and then it's in the guide as something to read. What there is to say is in Lessons.lua, and when in School.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, School = BN.UI, BN.School
local max = math.max
local format = string.format

local WIDE = 330
local TEACHER = 24                      -- his picture with the scholar's cap
local GAP, FIRST = 20, 2                -- seconds from one card to the next one, and until the very first
local STAYS = 100                       -- so long it waits for a click
local GOES = 0.8

local Card = {}

BN.Card = Card

local card                              -- the frame
local now                               -- what it shows: { kind = "lesson", "tool", "ask" or "hello", one, came, name, count, age }
local line = {}                         -- those that wait for their turn
local lastAt = -99                      -- when the last one has gone

-- may something come up right now? Whoever is dead only wants to hear about that.
local function Good(one)
  local dead = one.kind == "lesson" and one.one.key == "death"

  return not UnitAffectingCombat("player") and (dead or not UnitIsDeadOrGhost("player")) and not BN.GuideOpen() and not UI.Asking() and not BN.Tour:On() and not UnitInVehicle("player")
end

local function Away()
  if card then
    card:Hide()
  end

  now, lastAt = nil, GetTime()
end

-- the words for a module that has just come: its picture and its name
local function Module(name)
  local page = BN.PageOf(name)

  if name == "purse" then
    return 4, BN.Tongue("New: the small bar with your ashes")
  end

  return page and page.moo, page and BN.Tongue(page.title .. (page.second and " " .. page.second or "")) or ""
end

-- what the two buttons do
local function Yes()
  local what = now

  Away()

  if not what then
    return
  elseif what.kind == "lesson" then
    School.Read(what.one.key)
    School.Go(what.one.see)
  elseif what.kind == "tool" then
    BN.OpenPage(what.name)
  elseif what.kind == "ask" then
    School.Enrol()
  else
    BN.OpenPage("school")
  end
end

-- the second one, which some lessons have
local function Also()
  local what = now

  Away()

  if what and what.kind == "lesson" and what.one.also then
    School.Read(what.one.key)
    School.Go(what.one.also)
  end
end

local function No()
  local what = now

  Away()

  if what and what.kind == "lesson" then
    School.Read(what.one.key)
  elseif what and what.kind == "ask" then
    School.Begin("off")
    BN.Say("Moo School is still there when you want to look something up: /bull school.")
  end
end

local MENU = {
  { "guide", "Open the whole guide" },
  { "full", "Show me all modules now" },
  { "off", "No more of these cards" },
}

local function Paint()
  local lesson, tool, more, see, title, text = now.kind == "lesson" and now.one, nil, nil, nil, nil, nil

  if lesson then
    title, text, more, see, tool = lesson.title, lesson.text, lesson.more, lesson.see and (lesson.see[3] or "Show me"), now.came and lesson.tool
    card.icon:SetTexture(lesson.icon)
  elseif now.kind == "tool" then
    local page = BN.PageOf(now.name)

    title, text, see, tool = page.title .. (page.second and " " .. page.second or ""), page.tip, "Open it", now.name
  elseif now.kind == "ask" then
    title, see = "New here: Moo School", "Yes, help me"
    text = "Is Ebonhold still a bit much at times? I can explain each thing as soon as you run into it, and show only the modules that you need so far. Or everything at once, in one guide."
  else
    title, see = "You know some of it already", "Open the guide"
    text = BN.Speak("You've run into %d of these things before, so I don't bring them up one by one. They're marked in the guide. Whatever is new to you from now on gets a card like this one.", now.count)
  end

  UI.Show(card.icon, lesson)
  card.title:SetWidth(WIDE - (lesson and 146 or 112))
  card.title:SetText(title)
  card.text:SetText(text)
  card.more:SetText(more or "")
  card.no:Words(now.kind == "ask" and "No, I know my way" or now.kind == "tool" and "Later" or "Got it")
  card.yes:Words(see or "")
  UI.Show(card.yes, see)
  UI.Show(card.dots, now.kind ~= "ask")

  local y = 54 + max(12, card.text:GetHeight())

  if more then
    card.more:SetPoint("TOPLEFT", 14, -y - 7)
    y = y + 7 + card.more:GetHeight()
  end

  UI.Show(card.new, tool and now.kind == "lesson")

  if tool and now.kind == "lesson" then
    local moo, name = Module(tool)

    card.new:SetPoint("TOPLEFT", 12, -y - 9)
    UI.MooAt(card.new.moo, moo or TEACHER)
    card.new.name:SetText(tool == "purse" and name or BN.Speak("New in your bar: %s", name))
    y = y + 9 + 30
  end

  card.yes:SetPoint("TOPLEFT", 12, -y - 11)
  card.no:ClearAllPoints()

  if see then
    card.no:SetPoint("TOPLEFT", WIDE - 12 - 134, -y - 11)
  else
    card.no:SetPoint("TOPLEFT", 12, -y - 11)
  end

  local also = lesson and lesson.also

  UI.Show(card.also, also)

  if also then
    card.also:Words(also[3])
    card.also:ClearAllPoints()
    card.also:SetPoint("TOPLEFT", 12, -y - 11 - 26 - 5)
    y = y + 27
  end

  card:SetHeight(y + 11 + 26 + 11)
end

local function Live(self, elapsed)
  if not now then
    return
  end

  now.age = now.age + elapsed
  now.look = (now.look or 0) + elapsed

  -- five times a second is enough for the mouse
  if now.look > 0.2 then
    now.look = 0

    if MouseIsOver(self) then
      now.age = 1
      self:SetAlpha(1)
    end
  end

  if now.age < STAYS then
    return
  elseif now.age < STAYS + GOES then
    self:SetAlpha(1 - (now.age - STAYS) / GOES)
  else
    Away()
  end
end

local function Build()
  card = CreateFrame("Frame", "BullNecessitiesLesson", UIParent)
  card:Hide()
  card:SetWidth(WIDE)
  card:SetHeight(200)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  card:SetFrameStrata("DIALOG")
  card:SetToplevel(true)
  UI.Sizable(card, "lesson", false)
  -- at the left side, between the frames of the group and the chat
  UI.Place(card, "lesson", 24 + WIDE / 2 - UIParent:GetWidth() / 2, 50)
  UI.Drag(card, "lesson")
  UI.Fill(card, 0.075, 0.057, 0.1, 0.96)
  UI.Edge(card, 0.95)
  card.moo = UI.Moo(card, TEACHER, 9, -9, 38)
  card.title = UI.Line(card, "GameFontNormalLarge", 55, -11, WIDE - 112)
  card.under = UI.Line(card, "GameFontHighlightSmall", 55, -31, WIDE - 112)
  card.under:SetText("Moo School")
  card.under:SetTextColor(0.66, 0.6, 0.68)
  card.icon = UI.Icon(card, WIDE - 88, -10, 30)
  card.text = UI.Label(card, "GameFontHighlight", 14, -54, WIDE - 28)
  card.text:SetSpacing(1)
  card.more = UI.Label(card, "GameFontHighlightSmall", 14, -100, WIDE - 28)
  card.more:SetTextColor(0.78, 0.72, 0.6)
  card.more:SetSpacing(1)
  card.new = CreateFrame("Frame", nil, card)
  card.new:SetWidth(WIDE - 24)
  card.new:SetHeight(30)
  UI.Fill(card.new, 0.2, 0.14, 0.08, 0.9)
  card.new.moo = UI.Moo(card.new, TEACHER, 3, -3, 24)
  card.new.name = UI.Line(card.new, "GameFontNormal", 34, -9, WIDE - 64)
  card.yes = UI.Button(card, "", 12, -160, 166, Yes, "main", 26)
  card.no = UI.Button(card, "", WIDE - 146, -160, 134, No, "plain", 26)
  card.also = UI.Button(card, "", 12, -190, WIDE - 24, Also, "quiet", 22)
  card.cross = UI.Button(card, "", WIDE - 27, -8, 19, No, "quiet", 19)
  UI.Art(card.cross, "Cross", 3, -3, 13, 13, "OVERLAY")
  card.dots = UI.Button(card, "", WIDE - 49, -8, 19, function(self) UI.Menu(self, MENU, nil, 170) end, "quiet", 19)

  for index = -1, 1 do
    UI.Art(card.dots, "Dot", 7.5 + index * 5, -7.5, 4, 4, "OVERLAY"):SetVertexColor(1, 0.82, 0.45)
  end

  function card.dots.set(what)
    if what == "off" then
      Card.Clear()
      School.Begin("off")
      BN.Say("No more cards. Moo School is still there when you want to look something up: /bull school.")
    elseif what == "full" then
      School.Full(true)
      BN.Say("All modules are there now. The cards still come.")
    else
      Away()
      BN.OpenPage("school")
    end
  end

  UI.Tip(card.dots, "Moo School", "The whole guide, all modules at once, or no more of these cards.")
  UI.Tip(card, "Moo School", "It never comes up in a fight, and without a click it goes away by itself. Then it's in the guide. Drag it where you want to have it.")
  card:SetScript("OnUpdate", Live)
end

local function Look()
  if now and not card:IsShown() and Good(now) then
    -- a fight was in the way
    now.age = 0
    card:Show()
  elseif now and card:IsShown() and not Good(now) then
    card:Hide()
  elseif not now and line[1] and GetTime() - lastAt >= (lastAt < 0 and FIRST or line[1].kind == "lesson" and line[1].one.key == "death" and 0 or GAP) and Good(line[1]) then
    if not card then
      Build()
    end

    now = table.remove(line, 1)
    now.age = 0
    Paint()
    card:SetAlpha(1)
    card:Show()

    if BN.opt.sound then
      PlaySound("TutorialPopup")
    end
  end
end

local function Queue(one, first)
  if first then
    table.insert(line, 1, one)
  else
    line[#line + 1] = one
  end
end

function Card.Lesson(one, came)
  Queue({ kind = "lesson", one = one, came = came }, one.key == "death")
end

function Card.Tool(name)
  if BN.PageOf(name) then
    Queue({ kind = "tool", name = name })
  end
end

function Card.Hello(count)
  Queue({ kind = "hello", count = count }, true)
end

function Card.Clear()
  line = {}
  Away()
end

-- the frame, what it shows, and how many wait
function Card.Now()
  return card, now, #line
end

local LOGINS = 3                        -- whoever had this addon before is asked so often, as long as he doesn't click

BN.Start(function()
  BN.Every(0.5, function() BN.Safe(Look) end)
  BN.After(20, function()
    local asked = tonumber(BN.db.schoolasked) or 0

    if not School.Mode() and not BN.opt.first and asked < LOGINS then
      BN.db.schoolasked = asked + 1
      Queue({ kind = "ask" })
    end
  end)
end)
