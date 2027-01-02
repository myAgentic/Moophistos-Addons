-- Windows as links in the chat. "[Moo: Skill tree, Endless]" is only words for the game, so it can be said in every chat, and everybody can read it. Whoever has this addon sees a link instead: a click opens just that
-- window on just that tab, and a small note says how to get there yourself the next time, while the way lights up. Shift-click the head of a window to link it, or a line in "Find anything".
--
-- What can be linked is everything that "Find anything" always has: modules, settings, answers from Moo School, walkthroughs and the pages of the Tradesman Panel, and the tabs of the modules. The words are always the
-- English ones, whatever language somebody plays in.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Seek = BN.UI, BN.Seek
local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub
local max = math.max

local COLOR = "|cffffd166"
local PATTERN = "%[Moo: ([^%[%]|#]+)%]"
local WIDE = 250                        -- the note
local WAITS = 25                        -- seconds that it waits for the window, when a module has to be switched on first
local GLOWS = 14                        -- and that the way lights up

local To = {}

BN.LinkTo = To

-- The tabs of the pages, by the words on them. BN.OpenPage(page, key) opens each of them, and page.at() says which one shows. { key, words }
local TABS = {
  ash = { { "web", "The tree" }, { "soul", "Ashes and shards" }, { "essence", "Soul Essence" }, { "artisan", "Artisan Souls" }, { "endless", "Endless" } },
  echoes = { { "mine", "This life" }, { "build", "My build" }, { "all", "All Echoes" }, { "loads", "Loadouts" } },
  goals = { { "today", "Today" }, { "ready", "Am I ready?" }, { "after", "After level 80" }, { "prestige", "Prestige" } },
  stable = { { "mounts", "Mounts" }, { "pets", "Companions" }, { "prestige", "Prestige" } },
  settings = { { "modules", "Modules" }, { "rooms", "Look" }, { "self", "What it does for you" }, { "tomes", "Echoes and tree" }, { "look", "Pointer and map" }, { "alerts", "Alerts and chat" }, { "thanks", "Special Thanks" } },
  mooui = { { "styles", "Layouts" }, { "pieces", "Show and hide" }, { "market", "Marketplace" } },
  level = { { "after", "After level 80" } },
  friends = { { "friends", "Friends" }, { "guild", "Guild" }, { "builds", "Builds" }, { "find", "Find players" } },
  anvil = { { "gear", "Enhance my gear" }, { "learn", "Learn new affixes" }, { "known", "Known" }, { "unknown", "Unknown" }, { "others", "Give to others" } },
  meter = { { "fights", "Fights" }, { "test", "DPS test" }, { "feed", "Combat feed" }, { "log", "Fight log" } },
  web = { { "web", "Echo web" }, { "tree", "Skill tree" } },
  tomes = { { "mine", "Yours" }, { "others", "Others" }, { "swap", "Swap" } },
  belt = { { "board", "Call board" }, { "vendor", "Vendor" }, { "loot", "Auto loot" }, { "salvage", "Affixes" } },
  casino = { { "floor", "The floor" }, { "roulette", "Roulette" }, { "blackjack", "Blackjack" }, { "craps", "Craps" }, { "slots", "Slots" }, { "poker", "Poker" }, { "shop", "Shop" }, { "wardrobe", "Wardrobe" }, { "riches", "Leaderboard" } },
}

-- what one can type for a page, when that opens it and does nothing else
local TYPED = { ash = "ash", echoes = "mine", goals = "goals", stable = "stable", settings = "settings", mooui = "ui", friends = "friends", anvil = "anvil", web = "web", tomes = "tomes", belt = "belt",
  casino = "casino", raids = "raids", bossmods = "boss", siege = "siege", medals = "medals", moomog = "moomog", nodes = "nodes", path = "path", maker = "maker", school = "school", fishing = "fish", zoo = "zoo", moodex = "moodex", atlas = "atlas", farm = "farm", herdbook = "book", tree = "tree", chat = "chat" }

-- the pages without a tab in the bar of modules, besides those that the three dots at its end have (BN.MOREWINDOWS)
local INSIDE = { siege = "raids", ash = "tree" }

-- what a link was called before, when a window gets another name: old words = new words, both in small letters
local BEFORE = { ["affix forge, from old gear"] = "affix forge, learn new affixes" }

local LEAD = { page = "", lesson = "Guide, ", tour = "Walkthrough, ", set = "Settings, ", panel = "Tradesman Panel, " }

local index                             -- words in small letters -> { words, kind, page, tab, tabWords, run, moo, icon }

-- without what the link itself is made of
local function Clean(words)
  return strtrim(gsub(gsub(words, "|c%x%x%x%x%x%x%x%x", ""), "[%[%]|#]", ""), " ")
end

local function Title(page)
  return page.head or page.title and page.title .. (page.second and " " .. page.second or "") or page.label or "Settings"
end

local function Index()
  if index then
    return index
  end

  index = {}

  local function Add(words, one)
    words = Clean(words)
    one.words = words
    index[lower(words)] = index[lower(words)] or one
  end

  local function AddPage(page)
    local title = Title(page)

    -- it's a tab of Moo's Goals now
    if page.name == "prestige" then
      Add(title, { kind = "page", page = "goals", moo = page.moo, title = "Moo's Goals", tab = "prestige", tabWords = "Prestige", run = function() BN.OpenPage("goals", "prestige") end })
      return
    end

    Add(title, { kind = "page", page = page.name, moo = page.moo, title = title, run = function() BN.OpenPage(page.name) end })

    for _, tab in ipairs(TABS[page.name] or {}) do
      Add(title .. ", " .. tab[2], { kind = "page", page = page.name, moo = page.moo, title = title, tab = tab[1], tabWords = tab[2], run = function() BN.OpenPage(page.name, tab[1]) end })
    end
  end

  -- "Skill tree" is the window with the tree, and the page with that name in the menu has the saved ones, so its door counts
  for _, page in ipairs(BN.AllPages()) do
    AddPage(BN.PageOf(BN.Modules.Door(page)))
  end

  for _, page in ipairs(BN.AllPages()) do
    AddPage(page)
  end

  for name in pairs(TYPED) do
    if BN.HasPage(name) then
      AddPage(BN.PageOf(name))
    end
  end

  for _, one in ipairs(BN.MOREWINDOWS) do
    if BN.HasPage(one[1]) then
      AddPage(BN.PageOf(one[1]))
    end
  end

  -- and everything else that one can look for
  for _, one in ipairs(Seek.Always()) do
    if LEAD[one.kind] then
      Add(LEAD[one.kind] .. (one.head and one.head .. ": " or "") .. one.title, { kind = one.kind, page = one.kind == "set" and "settings" or one.kind == "lesson" and "school" or one.page, title = one.title, view = one.view,
        moo = one.moo, icon = one.icon, run = one.run })
    end
  end

  return index
end

-- Which window these words mean, or nil. When only the window is known and not its tab, because one of the two has another version, it's the window.
function To.Find(words)
  words = lower(strtrim(words or ""))
  words = BEFORE[words] or words

  local one = Index()[words]
  local first = not one and match(words, "^(.-), ")

  -- "Settings" alone says nothing about one of its settings
  return one or first and Index()[first] or nil, one ~= nil
end

-- everything that can be linked, for the checks
function To.All()
  return Index()
end

-- the words for the chat
function To.Text(words)
  return "[Moo: " .. Clean(words) .. "]"
end

-- what this window shows right now, in words, or nil
function To.Here(name)
  local page = name and BN.HasPage(name) and BN.PageOf(name)

  if not page then
    return nil
  end

  local at = page.at and page.at()

  for _, tab in ipairs(at and TABS[name] or {}) do
    if tab[1] == at then
      return Title(page) .. ", " .. tab[2]
    end
  end

  return Title(page)
end

-- a click with Shift on the head of a window
function To.Link(name)
  local words = To.Here(name)

  if words then
    PlaySound("igMainMenuOptionCheckBoxOn")
    BN.Links.Put(To.Text(words))
  end
end

-- the words of a line in "Find anything", or nil when that's something that only this character has
function To.Of(one)
  local words = LEAD[one.kind] and Clean(LEAD[one.kind] .. (one.head and one.head .. ": " or "") .. one.title)

  return words and Index()[lower(words)] and words or nil
end

-- In the chat

function To.Has(text)
  return type(text) == "string" and find(text, "[Moo: ", 1, true) ~= nil
end

-- Moo Chat gets many lines through the game's filters, so they come here a second time. One that's a link already becomes words first, or there'd be a link within the link.
function To.Dress(text)
  return (gsub(To.Plain(text), PATTERN, function(words)
    return To.Find(words) and format("%s|Hbnmoo:%s|h[Moo: %s]|h|r", COLOR, words, words) or nil
  end))
end

function To.Plain(text)
  if type(text) == "string" and find(text, "|Hbnmoo:", 1, true) then
    text = gsub(text, "|c%x%x%x%x%x%x%x%x|Hbnmoo:[^|]*|h(%[.-%])|h|r", "%1")
    text = gsub(text, "|Hbnmoo:[^|]*|h(%[.-%])|h", "%1")
  end

  return text
end

function To.Tip(tooltip, words)
  local one = To.Find(words)

  tooltip:AddLine(one and one.words or words, 1, 0.83, 0.45)
  tooltip:AddLine(BN.Tongue("Click: opens it, and shows how to get there yourself.\nShift-click: into the line that you're writing."), 0.85, 0.8, 0.86, true)
end

-- The note: how to get there yourself

local note, shown, till
local glows = {}                        -- frame -> its glow

local function Dark()
  for _, glow in pairs(glows) do
    UI.Pulse(glow, false, 0, 0, 0)
    glow:Hide()
  end
end

local function Glow(frame)
  if not frame then
    return
  end

  local glow = glows[frame]

  if not glow then
    glow = frame:CreateTexture(nil, "OVERLAY")
    glow:SetTexture(1, 0.78, 0.3, 0.55)
    glow:SetAllPoints()
    glow:SetBlendMode("ADD")
    glows[frame] = glow
  end

  glow:Show()
  UI.Pulse(glow, true, 0.1, 0.75)
end

-- the button of a tab on a page
local function TabButton(name, key)
  local parts = BN.Parts(name) or {}

  for _, what in ipairs({ "tabs", "views", "where" }) do
    local choice = parts[what]

    for _, button in ipairs(type(choice) == "table" and (choice.buttons or choice) or {}) do
      if type(button) == "table" and button.value == key then
        return button
      end
    end
  end
end

-- the steps, in words
local function Steps(one)
  local steps = {}

  if one.kind == "panel" then
    steps[1] = "Open Moophisto's Tradesman Panel, with /mtp or the coin at the minimap."
    steps[2] = BN.Speak("There it's: %s", BN.Tongue(one.title))
  elseif one.kind == "tour" then
    steps[1] = "Every window has the button Walkthrough at its top, and /bull walk has the list of all of them."
    steps[2] = BN.Speak("There it's: %s", BN.Tongue(one.title))
  elseif one.kind == "lesson" then
    steps[1] = BN.Speak("In the bar of modules: %s", BN.Tongue(Title(BN.PageOf("school"))))
    steps[2] = BN.Speak("There it's: %s", BN.Tongue(one.title))
    steps[3] = BN.Speak("Or type %s", "/bull school")
  elseif one.page == "settings" then
    steps[1] = "The gear at the top of every window opens the settings."
    steps[2] = (one.tabWords or one.view) and BN.Speak("There the tab: %s", BN.Tongue(one.tabWords or To.TabWords("settings", one.view))) or nil
    steps[#steps + 1] = one.kind == "set" and "It's the one that's lit up now." or nil
    steps[#steps + 1] = BN.Speak("Or type %s", "/bull settings")
  elseif one.page then
    local page, inside, more = BN.PageOf(one.page), INSIDE[one.page], nil

    for _, other in ipairs(BN.MOREWINDOWS) do
      more = more or other[1] == one.page and other[2]
    end

    steps[1] = more and BN.Speak("The three dots at the end of the bar of modules, and there: %s", BN.Tongue(more))
      or BN.Speak("In the bar of modules: %s", BN.Tongue(inside and (BN.PageOf(inside).title or Title(BN.PageOf(inside))) or page.first and page.title or Title(page)))
    steps[2] = inside and one.page ~= "ash" and BN.Speak("There the button: %s", BN.Tongue(Title(page))) or nil
    steps[#steps + 1] = one.tabWords and BN.Speak("There the tab: %s", BN.Tongue(one.tabWords)) or nil
    steps[#steps + 1] = TYPED[one.page] and BN.Speak("Or type %s", "/bull " .. TYPED[one.page]) or nil
  else
    steps[1] = BN.Speak("The magnifying glass at the top of every window finds it: %s", BN.Tongue(one.title))
  end

  return steps
end

To.Steps, To.TabButton, To.INSIDE = Steps, TabButton, INSIDE

function To.TabWords(name, key)
  for _, tab in ipairs(TABS[name] or {}) do
    if tab[1] == key then
      return tab[2]
    end
  end
end

local function Build()
  note = CreateFrame("Frame", "BullNecessitiesThere", UIParent)
  note:SetFrameStrata("DIALOG")
  note:SetToplevel(true)
  note:SetWidth(WIDE)
  note:SetHeight(100)
  UI.Fill(note, 0.12, 0.09, 0.15, 0.98)
  UI.Edge(note, 0.9)
  UI.Drag(note)
  note.moo = UI.Moo(note, 1, 9, -8, 26)
  note.icon = UI.Icon(note, 9, -8, 26)
  note.title = UI.Label(note, "GameFontHighlight", 42, -8, WIDE - 54)
  note.title:SetTextColor(1, 0.85, 0.5)
  note.head = UI.Line(note, "GameFontHighlightSmall", 12, -40, WIDE - 24)
  note.head:SetTextColor(0.72, 0.66, 0.74)
  note.steps = {}
  note.ok = UI.Button(note, "Got it", 12, -80, 90, function() To.Close() end, "main", 20)
  UI.Escape("BullNecessitiesThere")
  note:SetScript("OnHide", Dark)
  note:Hide()
end

function To.Close()
  shown, till = nil, nil

  if note then
    note:Hide()
  end
end

local function Fill(one)
  local steps = Steps(one)

  note.title:SetText(one.words)
  UI.Show(note.icon, one.icon)
  UI.Show(note.moo, not one.icon)

  if one.icon then
    note.icon:SetTexture(one.icon)
  else
    UI.MooAt(note.moo, one.moo or 1)
  end

  local y = -max(40, 14 + (note.title:GetHeight() or 14))

  note.head:ClearAllPoints()
  note.head:SetPoint("TOPLEFT", 12, y)
  note.head:SetText("How to get here yourself:")
  y = y - 16

  for number = 1, max(#steps, #note.steps) do
    local line = note.steps[number]

    if not line then
      line = UI.Label(note, "GameFontHighlightSmall", 24, -60, WIDE - 36)
      line.dot = UI.Art(note, "Dot", 12, -60, 7, 7, "ARTWORK")
      line.dot:SetVertexColor(1, 0.75, 0.3)
      note.steps[number] = line
    end

    UI.Show(line, steps[number])
    UI.Show(line.dot, steps[number])

    if steps[number] then
      line:SetText(steps[number])
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", 24, y)
      line.dot:ClearAllPoints()
      line.dot:SetPoint("TOPLEFT", 12, y - 3)
      y = y - max(12, line:GetHeight() or 12) - 5
    end
  end

  note.ok:ClearAllPoints()
  note.ok:SetPoint("TOPLEFT", 12, y - 3)
  note:SetHeight(-y + 31)
end

-- beside the window that has just opened: at its right, or at its left when there's no room
local function Place(window)
  note:ClearAllPoints()

  if window and window:GetRight() then
    local k = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local room = UIParent:GetWidth() - window:GetRight() * k

    if room > WIDE + 10 then
      note:SetPoint("TOPLEFT", window, "TOPRIGHT", 8, 0)
    elseif window:GetLeft() * k > WIDE + 10 then
      note:SetPoint("TOPRIGHT", window, "TOPLEFT", -8, 0)
    else
      note:SetPoint("TOPRIGHT", window, "TOPRIGHT", -12, -44)
    end
  else
    note:SetPoint("TOP", UIParent, "TOP", 0, -130)
  end
end

local function Show(one)
  if not note then
    Build()
  end

  Fill(one)
  Place(one.page and BN.WindowOf(one.page))
  note:Show()
  note:Raise()
  Dark()

  if one.page and one.kind == "page" then
    Glow(BN.Modules.TabOf(INSIDE[one.page] or one.page))
    Glow(one.tab and TabButton(one.page, one.tab))
  elseif one.page == "settings" then
    Glow(one.view and TabButton("settings", one.view))
  end

  till = GetTime() + GLOWS
end

-- the window isn't there yet when its module has to be switched on first, and then somebody answers a question before that
local function Look()
  if shown and not shown.there then
    if not shown.one.page or shown.one.kind == "tour" or BN.WindowOf(shown.one.page) then
      shown.there = true
      Show(shown.one)
    elseif GetTime() > shown.til then
      shown = nil
    end
  elseif shown and shown.one.page and shown.one.kind ~= "tour" and not BN.WindowOf(shown.one.page) then
    -- the window is gone, and so is the reason for the note
    To.Close()
  elseif till and GetTime() > till then
    till = nil
    Dark()
  end
end

-- a click on a link
function To.Open(words)
  local one, whole = To.Find(words)

  if not one then
    BN.Say("I don't know this window. Maybe it's only in a newer version of Bull Necessities by Moophisto.")
    return
  elseif not whole then
    BN.Say("I only know the window \"%s\", not that part of it. Maybe it's only in a newer version of Bull Necessities by Moophisto.", one.words)
  end

  To.Close()
  BN.Safe(one.run)
  shown = { one = one, til = GetTime() + WAITS }
  Look()
end

function To.Note()
  return note and note:IsShown() and note or nil
end

BN.Start(function()
  BN.Every(0.3, function()
    if shown or till then
      BN.Safe(Look)
    end
  end)
end)
