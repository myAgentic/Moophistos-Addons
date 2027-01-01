-- The very first start: one window with both choices that matter (Moophisto's order, January 1, 2027). How does somebody want to begin, bit by bit or with all of it at once, and which modules does he want to have? What
-- the answers do is in School.lua and Switch.lua. It's there again with /bull new, and with a button on the page Moo School.

local _, BN = ...

local UI, School, Switch = BN.UI, BN.School, BN.Switch
local floor, max = math.floor, math.max

local WIDE = 820
local LEFT, GAP = 24, 8                 -- the edge, and the room between two cards or columns
local EACH = (WIDE - 2 * LEFT - 2 * GAP) / 3
local WAYS_AT, CARD = 108, 96          -- where the three ways begin, and how high they are
local NEW_AT = WAYS_AT + CARD + 8
local MODS_AT = NEW_AT + 30
local LIST_AT = MODS_AT + 38
local ROW, HEAD = 19, 22                -- how high a module is, and a heading
local NAME = 104                        -- how wide its name is. What it is stands behind that, because nobody knows these names yet.

-- his picture, the way, what it means
local WAYS = {
  { 24, "Bit by bit", "Only a few things on your screen at first. A small card explains each new one when you run into it, and brings the module for it.", "bit" },
  { 9, "All at once", "All of your modules are there right away, and the guide opens: each part of the game, in the right order.", "all" },
  { 12, "I'll find out myself", "All of your modules right away, and no lessons. The guide is there when you want to look something up.", "off" },
}

-- the headings of Heads.lua, in three columns
local COLUMNS = { { "way", "long" }, { "hero" }, { "gold", "extra" } }

-- a page of another module, which can't be there without that one
local PART = { crafts = "panel", money = "panel" }

local window
local way                               -- which of the ways is chosen
local picked = {}                       -- the name of a module -> will it be on?

local function Title(page)
  return page.title .. (page.second and " " .. page.second or "")
end

-- The modules to choose from: those that the game has. The guide isn't one of them, the way decides about it.
local function Pages()
  local list = {}

  for _, page in ipairs(BN.AllPages()) do
    list[#list + 1] = page.name ~= "school" and Switch.There(page.name) and page or nil
  end

  return list
end

local function Pick(name, on)
  picked[name] = on and true or false

  for part, whole in pairs(PART) do
    if on and part == name then
      picked[whole] = true
    elseif not on and whole == name then
      picked[part] = false
    end
  end
end

local function Finish()
  local first = BN.opt.first
  local before = UnitLevel("player") > 2
  local mode = way

  -- the modules first, so that none comes up that nobody wants
  for _, page in ipairs(Pages()) do
    Switch.Set(page.name, picked[page.name])
  end

  -- then the answer, so that closing the window isn't taken for one
  School.Begin(mode, window.new.on, BN.Copy(School.Likes()))
  window:Hide()

  if mode == "off" then
    if first then
      -- the way it has always been: the tour, and then the first card
      BN.AskTour()
    end

    return
  end

  BN.opt.first = false
  -- not another question right after this one. The one for the tour comes with the next login, unless he learns it bit by bit.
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
  local count, later = 0, false
  local pages = Pages()

  for _, card in ipairs(window.ways) do
    local on = card.way == way

    UI.Show(card.mark, on)
    card:Look(on and "on" or "plain")
  end

  for _, page in ipairs(pages) do
    local on = picked[page.name]

    count = count + (on and 1 or 0)
    later = later or on ~= Switch.On(page.name) and Switch.Loads(page.name, on)
    window.ticks[page.name]:Set(on)
  end

  window.new:Usable(way == "bit")
  window.count:SetText(BN.Speak("%d of %d", count, #pages))
  window.when:SetText(way == "bit" and "Each of them comes when you first need it." or way and "All of them are there right away." or "")
  window.note:SetText(later and "One of these is an addon of its own. For that it counts from your next login on." or "")
  window.go:Usable(way ~= nil and count > 0)
end

local function Way(index, one)
  local x = LEFT + (index - 1) * (EACH + GAP)
  local card = UI.Button(window, "", x, -WAYS_AT, EACH, function()
    way = one[4]
    Paint()
  end, "plain", CARD)

  card.way = one[4]
  card.moo = UI.Moo(card, one[1], 8, -6, 36)
  card.name = UI.Line(card, "GameFontNormal", 50, -17, EACH - 76)
  card.name:SetText(one[2])
  card.words = UI.Label(card, "GameFontHighlightSmall", 10, -46, EACH - 20)
  card.words:SetTextColor(0.8, 0.75, 0.82)
  card.words:SetText(one[3])
  card.mark = UI.Art(card, "Tick", EACH - 26, -8, 20, 20, "OVERLAY")

  return card
end

-- all modules below their headings. Returns how deep the longest column is.
local function Modules()
  local deep = 0

  for column, heads in ipairs(COLUMNS) do
    local x, y = LEFT + (column - 1) * (EACH + GAP), LIST_AT

    for _, key in ipairs(heads) do
      for _, head in ipairs(BN.Heads.LIST) do
        local there = {}

        for _, page in ipairs(head[1] == key and Pages() or {}) do
          there[#there + 1] = BN.Heads.Of(page.name) == head and page or nil
        end

        if there[1] then
          UI.Line(window, "GameFontNormal", x, -y, EACH):SetText(head[2])
          y = y + HEAD
        end

        for _, page in ipairs(there) do
          local name = page.name
          local tick = UI.Tick(window, Title(page), x, -y, EACH, function(on)
            Pick(name, on)
            Paint()
          end)

          UI.Moo(tick, page.moo, 20, 0, 18)
          tick.label:ClearAllPoints()
          tick.label:SetPoint("TOPLEFT", 43, -4)
          tick.label:SetWidth(page.plain and NAME or EACH - 45)
          -- the whole name is in the tooltip
          tick.label:SetText(page.short or Title(page))

          if page.plain then
            tick.plain = UI.Line(tick, "GameFontHighlightSmall", 46 + NAME, -4, EACH - 48 - NAME)
            tick.plain:SetText(page.plain)
            tick.plain:SetTextColor(0.7, 0.64, 0.72)
          end

          UI.Tip(tick, Title(page), page.tip)
          window.ticks[name] = tick
          y = y + ROW
        end

        y = y + (there[1] and 8 or 0)
      end
    end

    deep = max(deep, y)
  end

  return deep
end

local function Build()
  window = UI.Popup("BullNecessitiesEnrol", WIDE, 400)
  window:ClearAllPoints()
  window:SetPoint("CENTER", 0, -20)
  window.face = UI.Face(window, WIDE / 2, 0)
  window.title = UI.Line(window, "GameFontNormalLarge", LEFT, -54, WIDE - 2 * LEFT, "CENTER")
  window.title:SetText("How do you want to begin?")
  window.text = UI.Line(window, "GameFontHighlight", LEFT, -78, WIDE - 2 * LEFT, "CENTER")
  window.text:SetTextColor(0.8, 0.75, 0.82)
  window.text:SetText("Choose a way, and the modules that you want. You can change both at any time.")

  local cross = UI.Button(window, "", WIDE - 32, -10, 22, function() window:Hide() end, "quiet", 22)

  UI.Art(cross, "Cross", 3, -3, 16, 16, "OVERLAY")
  window.ways, window.ticks = {}, {}

  for index, one in ipairs(WAYS) do
    window.ways[index] = Way(index, one)
  end

  window.new = UI.Tick(window, "I'm new to World of Warcraft, too", LEFT, -NEW_AT, 2 * EACH, function() end)
  UI.Tip(window.new, "I'm new to World of Warcraft, too", "With \"Bit by bit\" I also explain things like talents and the auction house then.")

  UI.Line(window, "GameFontNormalLarge", LEFT, -MODS_AT, 330):SetText("Which modules do you want?")
  window.when = UI.Line(window, "GameFontHighlightSmall", LEFT, -MODS_AT - 19, 400)
  window.when:SetTextColor(0.8, 0.75, 0.82)
  window.count = UI.Line(window, "GameFontHighlightSmall", WIDE - LEFT - 260, -MODS_AT - 6, 90, "RIGHT")
  window.count:SetTextColor(0.66, 0.6, 0.68)

  for index, all in ipairs({ true, false }) do
    window[all and "all" or "none"] = UI.Button(window, all and "All" or "None", WIDE - LEFT - 160 + (index - 1) * 82, -MODS_AT, 78, function()
      for _, page in ipairs(Pages()) do
        Pick(page.name, all)
      end

      Paint()
    end, "quiet", 22)
  end

  local y = Modules() + 4

  window.note = UI.Line(window, "GameFontHighlightSmall", LEFT, -y, WIDE - 2 * LEFT)
  window.note:SetTextColor(0.9, 0.72, 0.4)
  y = y + 20
  window.tongues = BN.LanguageChoice(window, LEFT, -y - 4)
  window.go = UI.Button(window, "Let's go", WIDE - LEFT - 200, -y, 200, Finish, "main", 30)
  window:SetHeight(floor(y + 50))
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

  way = School.Mode()
  picked = {}

  for _, page in ipairs(Pages()) do
    picked[page.name] = Switch.On(page.name)
  end

  window.new:Set(School.New())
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

-- the window, the way that's chosen, and what's picked
function School.Window()
  return window, way, picked
end
