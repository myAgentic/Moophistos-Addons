-- When something breaks: the last errors of Moophisto's addons, what was going on when they came, and which other addons are on. "Ideas or bugs?" makes one text of it that one can paste into Discord. It's
-- written so that the one who fixes it needs nothing else: the error and where it was, the way to it, the last things that were clicked, all versions, and everything else that's on.
--
-- A small note says when something of ours has broken, never in a fight, and a click on it opens that text. A list of the other addons says which of them do the same as one of ours.
--
-- The same file is in all of the addons that have it. The newest one counts, like with Herd.lua, and it belongs to that one: what it changes there are herd:Trouble, herd:Report and herd:Ideas.

local CreateFrame = MooSize.Frame
local VERSION = 3
local herd = _G.MooHerd

if type(herd) ~= "table" then
  return
elseif (herd.reporter or 0) >= VERSION then
  -- a newer Herd.lua than the one before has its own simple ones of these: the ones from here come back
  for name, run in pairs(herd.reports) do
    herd[name] = run
  end

  return
end

herd.reporter = VERSION

local find, format, gsub, lower, match, sub = string.find, string.format, string.gsub, string.lower, string.match, string.sub
local floor, max, min = math.floor, math.max, math.min

local DISCORD = "ibryguy"               -- Moophisto's name there
local FORUM = "https://discord.com/channels/1429854156444794884/"
-- the folder of an addon: its letter, its thread in Discord
local OURS = { BullNecessities = { "B", "1586636054205571314" }, DungeonLockoutCountdown = { "C", "1587350861519126630" }, FrostveilFinder = { "F", "1585863739888893972" }, MooRanks = { "M", "1585922621285859471" },
  MoophistosTradesmanPanel = { "T", "1586225454434746368" } }
local WHOLE = 1880                      -- so long a report can be: one message in Discord takes 2,000 letters
local KEPT, THEIRS, STEPS = 12, 3, 9    -- how many errors stay, how many of other addons, and how many of the last things that were done
local LASTS = 7 * 86400                 -- so long an error of an earlier day is still worth something
local AFTER, BETWEEN, SHOWS = 6, 300, 25        -- the note comes so many seconds after an error at the earliest, not more often than every five minutes, and stays so long
local ROWS, LINE = 13, 20               -- the list of the other addons

-- What does the same as something of ours: in a few words, and what one can do about it. needs: only when that one of ours is there. The names are the beginnings of folders, in small letters.
local SAME = {
  { needs = "T", { "bagnon", "arkinventory", "adibags", "baudbag", "onebag", "combuctor", "cargbags", "bagshui", "tbag" }, "Bags and bank", "Moo's Piggy Bank opens at a bank, too. Its tick \"Show this at every bank\" decides which one you see." },
  { needs = "T", { "postal", "bulkmail", "mailopener", "ct_mail", "easymail" }, "Mailbox", "Both want to open it. The panel's settings have a tick for its own page." },
  { needs = "T", { "auctionator", "auc-", "auctionlite", "tradeskillmaster", "auctioneer", "auctionmaster" }, "Auction house", "They can be there together, but let only one of them scan at a time." },
  { needs = "B", { "prat", "chatter", "wim", "basicchatmods", "chatsounds" }, "Chat", "When Moo Chat is your only chat, the other one isn't needed." },
  { needs = "B", { "echopicker", "echoarchitect", "ebonbuilds", "echohelper", "autoecho" }, "Picks Echoes", "Only one of them should pick, or they get in each other's way." },
  { needs = "B", { "autocallboard", "callboard" }, "Call board", "Only one of them should take contracts and turn them in." },
  { needs = "B", { "autoashtree", "skilltreeauto" }, "Skill tree", "Only one of them should spend your ashes." },
  { needs = "B", { "scrap", "selljunk", "autoprofit", "gnomeseller", "peddler" }, "Sells gray things", "One that does it is enough." },
  { { "elvui", "tukui", "dragonui" }, "Changes most windows", "If one of ours looks odd with it, send a report." },
}
local BOTH, EITHER = "Much of what ours do", "Echoes, contracts and trading by itself: switch those on in only one of them."

local started = GetTime()
local steps = {}                        -- the last things that were done: { at, text }, the newest one last
local theirs = {}                       -- the last errors of other addons: { text, at }
local caught                            -- what Catch has seen of an error: { text, stack, locals }
local note, card, others                -- the small note, the window, and the list of other addons
local due, noted, notedAt = nil, {}, -999       -- the error that the note is for, those that had one, and when that was
local busy = false

-- One of the addons can know other languages, see Herd.lua
local function Speak(text, ...)
  -- other languages know a text by what it says, with its numbers in it
  local words = select("#", ...) > 0 and format(text, ...) or text

  return type(herd.Tongue) == "function" and herd.Tongue(words) or words
end

-- the first of our addons that's there: its place for what stays is the one for all of them
local function Book()
  local one = herd.addons[herd.order[1] or ""]

  return one and one.db or nil
end

local function List()
  local book = Book()

  if not book then
    return {}
  end

  if type(book.troubles) ~= "table" then
    book.troubles = {}
  end

  return book.troubles
end

-- Whose error is it? The letter of one of ours, or nil. through: ours was only on the way to it.
local function Whose(text, stack)
  for folder, one in pairs(OURS) do
    if find(text or "", folder, 1, true) then
      return one[1]
    end
  end

  for folder in pairs(OURS) do
    if find(stack or "", folder, 1, true) then
      return nil, true
    end
  end
end

-- so many letters of a text. A letter with an accent is made of two bytes, and half of one would be a black diamond.
local function Cut(text, most)
  if #text <= most then
    return text
  end

  while most > 0 and string.byte(text, most + 1) >= 128 and string.byte(text, most + 1) < 192 do
    most = most - 1
  end

  return sub(text, 1, most)
end

-- What was done last, in a few words: "page tomes", "click Sort it". Only words of ours belong in here, no names of players and nothing out of a chat.
function herd:Step(text)
  local last = steps[#steps]

  if type(text) ~= "string" or last and last[2] == text and time() - last[1] < 2 then
    return
  end

  if #steps >= STEPS then
    table.remove(steps, 1)
  end

  steps[#steps + 1] = { time(), Cut(gsub(text, "%s+", " "), 46) }
end

-- Goes along with xpcall: the way to the error is only there as long as it's still happening
function herd.Catch(problem)
  local stack, inside = _G.debugstack, _G.debuglocals

  caught = { text = problem }

  if stack then
    caught.stack = select(2, pcall(stack, 3, 14, 4))
  end

  if inside then
    caught.locals = select(2, pcall(inside, 3))
  end

  return problem
end

-- "Interface\AddOns\X\Y.lua:12: in function `Z'" as "X\Y.lua:12 in Z", one behind the other
local function Way(stack)
  local list = {}

  for line in string.gmatch(type(stack) == "string" and stack or "", "[^\n]+") do
    local at, rest = match(line, "([^\\/]+[\\/][^\\/:]+%.lua:%d+):?(.*)$")

    if at and not find(at, "Report%.lua") then
      local name = match(rest, "in function [`']([^`']+)'")

      list[#list + 1] = name and at .. " " .. name or at
    end
  end

  return table.concat(list, " < ")
end

-- What the function had in its hands: numbers and yes or no as they are, of texts only how long they are
local function Hands(text)
  local list = {}

  for line in string.gmatch(type(text) == "string" and text or "", "[^\n]+") do
    local name, value = match(line, "^([%w_%(%)%*]+) = (.*)$")

    if name and not find(name, "^%(%*temp") then
      local words = match(value, '^"(.*)"$') or match(value, '^"(.*)$')

      value = words and format("text(%d)", #words) or match(value, "^(<table>)") and "table" or match(value, "^(<function>)") and "function" or match(value, "^<userdata>") and "frame" or sub(value, 1, 18)

      if value ~= "function" then
        list[#list + 1] = name .. "=" .. value
      end
    end
  end

  return Cut(table.concat(list, " "), 260)
end

local function Before()
  local list = {}

  for index, step in ipairs(steps) do
    list[index] = date("%H:%M:%S", step[1]) .. " " .. step[2]
  end

  return table.concat(list, ", ")
end

-- without the folders that are the same for all. The game itself cuts a long one off at the front: "...terface\AddOns\X\Y.lua".
local function Short(text)
  text = gsub(gsub(tostring(text), "%.%.%.%a*[\\/]*AddOns[\\/]+", ""), "Interface[\\/]+AddOns[\\/]+", "")

  return Cut(gsub(text, "%s+", " "), 420)
end

local function Place()
  local inside, kind = IsInInstance()

  return (GetZoneText() or "?") .. (inside and " (" .. (kind or "?") .. ")" or "") .. (UnitAffectingCombat("player") and ", in a fight" or "")
end

-- An error of one of ours. quiet: it doesn't need a note
function herd:Trouble(letter, text, quiet)
  if type(text) ~= "string" or text == "" then
    return
  end

  local list, was = List(), caught and caught.text == text and caught or {}
  local short = Short(text)

  caught = nil

  for index, one in ipairs(list) do
    -- the same one again only counts up
    if one.text == short then
      one.count, one.at = (one.count or 1) + 1, time()
      table.insert(list, 1, table.remove(list, index))

      return
    end
  end

  table.insert(list, 1, { letter = letter, text = short, way = Cut(Way(was.stack), 520), hands = Hands(was.locals), at = time(), count = 1, where = Place(), before = Before(), since = floor(GetTime() - started),
    version = herd.addons[letter] and herd.addons[letter].version or nil })

  while #list > KEPT do
    table.remove(list)
  end

  if not quiet and not noted[short] then
    noted[short] = true
    due = { at = GetTime(), one = list[1] }
  end
end

-- What the game itself hears of: errors behind a click, and those of other addons
local lastText, lastAt = nil, -99

local function Heard(problem, stack, locals)
  if busy or type(problem) ~= "string" then
    return
  end

  busy = true
  lastText, lastAt = problem, GetTime()

  local list = List()
  local letter, through = Whose(problem, stack)

  if list[1] and list[1].text == Short(problem) and time() - list[1].at < 2 then
    -- ours have told about it already
    letter = nil
  elseif letter then
    caught = { text = problem, stack = stack, locals = locals }
    herd:Trouble(letter, problem)
  elseif not (theirs[1] and theirs[1].text == Short(problem)) then
    table.insert(theirs, 1, { text = Short(problem), at = time(), through = through })
    theirs[THEIRS + 1] = nil
  end

  busy = false
end

local function Listen()
  local grabber, get, set = _G.BugGrabber, _G.geterrorhandler, _G.seterrorhandler

  -- somebody else takes care of all errors already, and tells about them
  if type(grabber) == "table" and type(grabber.RegisterCallback) == "function" then
    pcall(grabber.RegisterCallback, herd, "BugGrabber_BugGrabbed", function(_, one)
      if type(one) == "table" then
        pcall(Heard, one.message, one.stack, one.locals)
      end
    end)
  end

  if get and set then
    local old = get()
    local stack, inside = _G.debugstack, _G.debuglocals

    set(function(problem)
      -- one that comes with every picture that the game draws only counts once in a second
      if not busy and (problem ~= lastText or GetTime() - lastAt > 1) then
        pcall(Heard, problem, stack and stack(2, 14, 4), inside and inside(2))
      end

      return old and old(problem)
    end)
  end
end

-- The other addons

-- { { name = the folder, title, version, same = what does the same as something of ours }, ... }: all that are on, without ours and without the game's own ones
function herd:Others()
  local list = {}

  for index = 1, GetNumAddOns() or 0 do
    local folder, title = GetAddOnInfo(index)

    if folder and IsAddOnLoaded(index) and not OURS[folder] and not find(folder, "^Blizzard_") then
      local small, same, advice = lower(folder), nil, nil

      for _, one in pairs(herd.addons) do
        if one.other == folder then
          same, advice = BOTH, EITHER
        end
      end

      for _, one in ipairs(SAME) do
        for _, start in ipairs(not same and (not one.needs or herd.addons[one.needs]) and one[1] or {}) do
          if sub(small, 1, #start) == start then
            same, advice = one[2], one[3]
          end
        end
      end

      list[#list + 1] = { name = folder, title = gsub(gsub(title or folder, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""), version = GetAddOnMetadata(folder, "Version"), same = same, advice = advice }
    end
  end

  table.sort(list, function(a, b)
    if (a.same ~= nil) ~= (b.same ~= nil) then
      return a.same ~= nil
    end

    return lower(a.name) < lower(b.name)
  end)

  return list
end

-- The text

local function Clean(text)
  return (gsub(gsub(gsub(gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""), "|", "/"), "`", "'"))
end

-- four letters that are the same for the same error, so that two reports of it can be told from two bugs
local function Mark(text)
  local value = 7

  for index = 1, #text do
    value = (value * 31 + string.byte(text, index)) % 65521
  end

  return format("%04X", value)
end

local function Old(at)
  local seconds = time() - at

  return seconds < 90 and "just now" or seconds < 5400 and format("%d min ago", floor(seconds / 60)) or seconds < 172800 and format("%d h ago", floor(seconds / 3600)) or format("%d days ago", floor(seconds / 86400))
end

-- A text to paste into Discord. says: what somebody has written about it. one: the error that it's about, nil for the last one of today.
function herd:Report(says, one)
  local lines, list = {}, List()

  one = one or list[1]

  local function Line(name, text, most)
    if text and text ~= "" then
      lines[#lines + 1] = name .. ": " .. Clean(most and #text > most and Cut(text, most) .. "..." or text)
    end
  end

  lines[1] = "BN bug report" .. (one and " #" .. Mark(gsub(one.text, "%d+", "0")) or "")
  Line("says", says and strtrim(gsub(says, "%s+", " ")), 300)

  if one then
    Line("error", one.text)
    Line("way", one.way)
    Line("hands", one.hands)
    Line("when", format("%s, %s, %d s after the login%s%s", date("%Y-%m-%d %H:%M", one.at), Old(one.at), one.since or 0, (one.count or 1) > 1 and format(", %d times", one.count) or "", one.version and ", with " .. one.version or ""))
    Line("where", one.where)
    Line("before", one.before)
  else
    Line("error", "none")
    Line("where", Place())
    Line("before", Before())
  end

  local mine = {}

  for _, letter in ipairs(herd.order) do
    mine[#mine + 1] = herd.addons[letter].name .. " " .. herd.addons[letter].version
  end

  Line("mine", table.concat(mine, ", "))

  local half = {}

  for folder in pairs(MooSize.half or {}) do
    half[#half + 1] = folder
  end

  if half[1] then
    Line("half", "the game hasn't been started again since the update of " .. table.concat(half, ", ") .. ", so new files are missing")
  end

  local version, build = GetBuildInfo()

  Line("me", format("level %d %s, %s, game %s (%s), %s, scale %.2f, %d fps", UnitLevel("player") or 0, UnitClass("player") or "?", GetLocale() or "?", version or "?", tostring(build or "?"), GetCVar("gxResolution") or "?",
    UIParent:GetEffectiveScale(), floor(GetFramerate() or 0)))

  for _, letter in ipairs(herd.order) do
    local run = herd.notes and herd.notes[letter]
    local ok, words = pcall(run or type, "")

    if run and ok and type(words) == "string" then
      Line("note", words, 220)
    end
  end

  for index, other in ipairs(list) do
    if other ~= one and index <= 3 then
      Line("also", format("%s (%s, %d times)", other.text, Old(other.at), other.count or 1), 170)
    end
  end

  for _, other in ipairs(theirs) do
    Line(other.through and "their error, through ours" or "their error", other.text, 150)
  end

  -- everything else that's on, as many as there's room for
  local names, room = {}, WHOLE - #table.concat(lines, "\n") - 40
  local all = self:Others()

  for index, other in ipairs(all) do
    local name = Clean(other.name .. (other.version and " " .. sub(other.version, 1, 12) or ""))

    if room - #name - 2 < 0 then
      names[#names + 1] = format("and %d more", #all - index + 1)
      break
    end

    names[#names + 1], room = name, room - #name - 2
  end

  Line(format("others (%d)", #all), all[1] and table.concat(names, ", ") or "none")

  return "```\n" .. Cut(table.concat(lines, "\n"), WHOLE + 60) .. "\n```"
end

-- The window

local function Label(parent, font, x, y, width, text)
  local label = MooSize.Text(parent, font)

  label:SetPoint("TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  MooSkin.Ink(label, "ink")
  label:SetText(text or "")

  return label
end

local function Window(name, width, height, title)
  local window = CreateFrame("Frame", name, UIParent)

  window:SetWidth(width)
  window:SetHeight(height)
  window:SetPoint("CENTER", 0, 30)
  window:SetFrameStrata("FULLSCREEN_DIALOG")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self) self:StartMoving() end)
  window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  window:Hide()
  tinsert(type(UIMenus) == "table" and UIMenus or UISpecialFrames, name)

  MooSkin.Fill(MooSkin.Soft(window, nil, 8), "ground")
  MooSkin.Edge(window, 0.8)
  window.title = Label(window, "GameFontNormalLarge", 24, -20, width - 76, title)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", -8, -8)
  close:SetScript("OnClick", function() window:Hide() end)

  return window
end

-- main: the golden one, for what comes next
local function Button(parent, text, x, y, width, run, main)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(text)
  button:SetScript("OnClick", run)
  MooSkin.Push(button, main and "main" or "quiet")

  return button
end

-- only words, for what hardly anybody needs: small:Write(text)
local function Small(parent, x, y, run)
  local small = CreateFrame("Button", nil, parent)

  small:SetPoint("TOPLEFT", x, y)
  small:SetHeight(14)
  small.label = MooSkin.Ink(MooSize.Text(small, "GameFontHighlightSmall"), "soft")
  small.label:SetPoint("LEFT")
  small:SetScript("OnClick", run)
  small:SetScript("OnEnter", function(self) MooSkin.Ink(self.label, "ink") end)
  small:SetScript("OnLeave", function(self) MooSkin.Ink(self.label, "soft") end)

  function small:Write(text)
    self.label:SetText(text)
    self:SetWidth(max(1, self.label:GetStringWidth()))
  end

  return small
end

local boxes = 0

local function Box(parent, x, y, width, letters)
  boxes = boxes + 1

  local box = CreateFrame("EditBox", "MooReportBox" .. boxes, parent, "InputBoxTemplate")

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  return box
end

-- the text goes into the clipboard by itself where the game can do that, or it's marked, and Ctrl+C does it
local function Copy(box, text)
  box:SetText(text)
  box:SetFocus()
  box:HighlightText()

  if type(_G.CopyToClipboard) == "function" and pcall(_G.CopyToClipboard, text) then
    card.state:SetText(Speak("Copied. Paste it with Ctrl+V."))
  else
    card.state:SetText(Speak("Press Ctrl+C now, and paste it with Ctrl+V."))
  end
end

local function Fill()
  card.text:SetText(herd:Report(card.says:GetText(), card.one))
  card.text:SetCursorPosition(0)
end

-- the thread of the suite when it's there, or else of the addon that has the error, or of the first one
local function Thread(one)
  local want = herd.addons.B and "B" or one and one.letter or herd.order[1]

  for _, ours in pairs(OURS) do
    if ours[1] == want then
      return FORUM .. ours[2]
    end
  end

  return FORUM .. OURS.BullNecessities[2]
end

local function Build()
  card = Window("MooReport", 520, 486, Speak("Ideas or bugs?"))
  card.head = MooSkin.Ink(Label(card, "GameFontHighlightSmall", 24, -48, 472), "soft")
  card.head:SetHeight(28)
  card.head:SetJustifyV("TOP")
  Label(card, "GameFontHighlight", 24, -84, 472, Speak("1. What happened?"))
  card.says = Box(card, 29, -104, 467, 300)
  card.says:SetScript("OnTextChanged", function() Fill() end)
  Label(card, "GameFontHighlight", 24, -138, 472, Speak("2. Copy the report"))

  local back = CreateFrame("Frame", nil, card)

  back:SetPoint("TOPLEFT", 24, -158)
  back:SetWidth(472)
  back:SetHeight(134)
  MooSkin.Fill(MooSkin.Soft(back, nil, 6), "sunk")

  local scroll = CreateFrame("ScrollFrame", "MooReportScroll", back, "UIPanelScrollFrameTemplate")

  scroll:SetPoint("TOPLEFT", 6, -6)
  scroll:SetPoint("BOTTOMRIGHT", -26, 6)
  card.text = CreateFrame("EditBox", "MooReportText", scroll)
  card.text:SetMultiLine(true)
  card.text:SetFontObject(MooSize.Font("GameFontHighlightSmall"))
  card.text:SetWidth(428)
  card.text:SetHeight(120)
  card.text:SetAutoFocus(false)
  card.text:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  scroll:SetScrollChild(card.text)

  card.copy = Button(card, Speak("Copy the report"), 24, -302, 170, function() Copy(card.text, herd:Report(card.says:GetText(), card.one)) end, true)
  card.state = MooSkin.Ink(Label(card, "GameFontHighlightSmall", 206, -307, 290), "good")
  Label(card, "GameFontHighlight", 24, -340, 472, Speak("3. Paste it in Discord"))
  MooSkin.Ink(Label(card, "GameFontHighlightSmall", 24, -365, 112, Speak("In the thread")), "soft")
  card.link = Box(card, 145, -360, 229, 120)
  Button(card, Speak("Copy the link"), 382, -359, 114, function() Copy(card.link, Thread(card.one)) end)
  MooSkin.Ink(Label(card, "GameFontHighlightSmall", 24, -393, 112, Speak("As a message to him")), "soft")
  card.name = Box(card, 145, -388, 229, 40)
  Button(card, Speak("Copy the name"), 382, -387, 114, function() Copy(card.name, DISCORD) end)
  card.tick = CreateFrame("CheckButton", "MooReportTick", card, "UICheckButtonTemplate")
  card.tick:SetWidth(22)
  card.tick:SetHeight(22)
  card.tick:SetPoint("TOPLEFT", 20, -424)
  card.tick:SetScript("OnClick", function(self)
    local book = Book()

    if book then
      book.quietbugs = not self:GetChecked() and true or nil
    end
  end)
  MooSkin.Ink(Label(card, "GameFontHighlightSmall", 46, -429, 450, Speak("Tell me with a small note when something breaks, never in a fight")), "soft")

  -- what isn't about the report is small, at the foot
  card.others = Small(card, 24, -462, function() herd:ShowOthers() end)
  card.tip = Small(card, 0, 0, function()
    card:Hide()
    herd:Tip()
  end)
  card.tip:ClearAllPoints()
  card.tip:SetPoint("LEFT", card.others, "RIGHT", 20, 0)
  card.tip:Write(Speak("Tip the creator"))
end

-- one: an error that it's about, or nil for the last one
function herd:Ideas(one)
  if not card then
    Build()
  end

  one = type(one) == "table" and one.text and one or List()[1]
  card.one = one
  card.head:SetText(one and "|cffff8b57" .. Speak("This broke:") .. "|r " .. sub(one.text, 1, 150) .. " |cffa99fae(" .. Speak(Old(one.at)) .. ")|r" or Speak("Something doesn't work, or you have an idea? Moophisto reads every message."))
  card.says:SetText("")
  Fill()
  card.link:SetText(Thread(one))
  card.link:SetCursorPosition(0)
  card.name:SetText(DISCORD)
  card.state:SetText("")
  card.others:Write(Speak("Other addons: %d", #self:Others()))
  card.tick:SetChecked(not (Book() and Book().quietbugs) and 1 or nil)
  card:Show()
  card:Raise()
end

-- The list of the other addons
function herd:ShowOthers()
  if not others then
    others = Window("MooReportOthers", 520, 112 + ROWS * LINE, Speak("Other addons that are on"))
    others.head = MooSkin.Ink(Label(others, "GameFontHighlightSmall", 24, -48, 472), "soft")
    others.rows, others.first = {}, 1

    for index = 1, ROWS do
      local row = {}

      row.name = Label(others, "GameFontHighlight", 24, -88 - (index - 1) * LINE, 300)
      row.name:SetHeight(14)
      row.same = Label(others, "GameFontHighlightSmall", 332, -89 - (index - 1) * LINE, 164)
      row.same:SetHeight(12)
      MooSkin.Ink(row.same, "warn")
      row.area = CreateFrame("Frame", nil, others)
      row.area:SetPoint("TOPLEFT", 18, -84 - (index - 1) * LINE)
      row.area:SetWidth(484)
      row.area:SetHeight(LINE)
      row.area:EnableMouse(true)
      row.area:SetScript("OnEnter", function(self)
        if row.one then
          GameTooltip:SetOwner(self, "ANCHOR_TOP")
          GameTooltip:SetText(row.one.title .. (row.one.version and " " .. row.one.version or ""), 1, 0.82, 0.4)
          GameTooltip:AddLine(row.one.same and Speak(row.one.same) .. ": " .. Speak(row.one.advice) or Speak("Does nothing that one of ours does."), 1, 1, 1, 1)
          GameTooltip:Show()
        end
      end)
      row.area:SetScript("OnLeave", function() GameTooltip:Hide() end)
      others.rows[index] = row
    end

    others:EnableMouseWheel(true)
    others:SetScript("OnMouseWheel", function(self, turn)
      self.first = max(1, min(self.first - turn * 3, #self.list - ROWS + 1))
      self:Draw()
    end)

    function others:Draw()
      for index, row in ipairs(self.rows) do
        local one = self.list[self.first + index - 1]

        row.one = one
        row.name:SetText(one and one.name .. (one.version and " |cffa99fae" .. sub(one.version, 1, 10) .. "|r" or "") or "")
        row.same:SetText(one and one.same and Speak(one.same) or "")
      end
    end
  end

  others.list, others.first = self:Others(), 1

  local same = 0

  for _, one in ipairs(others.list) do
    same = same + (one.same and 1 or 0)
  end

  others.head:SetText(#others.list == 0 and Speak("No other addon is on, so it can't be a clash with one.") or Speak("%d are on, and %d of them do something that one of ours does, too. Those are at the top. Hold your mouse over one for more.", #others.list, same))
  -- no higher than what's in it
  others:SetHeight(#others.list == 0 and 84 or 112 + min(ROWS, #others.list) * LINE)
  others:Draw()
  others:Show()
  others:Raise()
end

-- The note

local function Note(one)
  if not note then
    -- it lies over the game, so it's dark in both looks
    note = MooSkin.Night(CreateFrame("Button", "MooReportNote", UIParent))
    note:SetWidth(420)
    note:SetHeight(48)
    note:SetPoint("TOP", 0, -150)
    note:SetFrameStrata("DIALOG")
    note:SetToplevel(true)
    note:SetClampedToScreen(true)
    note:SetMovable(true)
    note:RegisterForDrag("LeftButton")
    note:SetScript("OnDragStart", function(self) self:StartMoving() end)
    note:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)

    MooSkin.Fill(MooSkin.Soft(note, nil, 8), "ground")
    MooSkin.Edge(note, 0.8)
    MooSkin.Fill(MooSkin.Soft(note, "HIGHLIGHT", 8), "veil")

    local sign = note:CreateTexture(nil, "ARTWORK")

    sign:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
    sign:SetWidth(30)
    sign:SetHeight(30)
    sign:SetPoint("LEFT", 10, 0)
    note.what = Label(note, "GameFontHighlight", 48, -9, 340)
    note.what:SetHeight(14)
    note.more = MooSkin.Ink(Label(note, "GameFontHighlightSmall", 48, -27, 340, Speak("Click: a text for Moophisto, so that he can fix it")), "soft")
    note.more:SetHeight(12)

    local close = CreateFrame("Button", nil, note, "UIPanelCloseButton")

    close:SetWidth(24)
    close:SetHeight(24)
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() note:Hide() end)
    note:SetScript("OnClick", function(self)
      self:Hide()
      herd:Ideas(self.one)
    end)
    note:SetScript("OnUpdate", function(self, elapsed)
      if not MouseIsOver(self) then
        self.left = self.left - elapsed
      end

      if self.left <= 0 or UnitAffectingCombat("player") then
        self:Hide()
      end
    end)
  end

  local mine = herd.addons[one.letter]

  note.one, note.left = one, SHOWS
  note.what:SetText(Speak("Something broke in %s", mine and mine.name or "?"))
  note:Show()
  notedAt = GetTime()
end

-- What happens around it: enough to know what was going on

local EVENTS = { PLAYER_REGEN_DISABLED = "a fight begins", PLAYER_REGEN_ENABLED = "the fight is over", AUCTION_HOUSE_SHOW = "auction house", BANKFRAME_OPENED = "bank", MAIL_SHOW = "mailbox", MERCHANT_SHOW = "vendor",
  TRADE_SHOW = "trade", PLAYER_DEAD = "dead", TRADE_SKILL_SHOW = "profession" }

local frame = herd.reportFrame or CreateFrame("Frame")

herd.reportFrame = frame

for event in pairs(EVENTS) do
  frame:RegisterEvent(event)
end

frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ADDON_ACTION_BLOCKED")
frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
frame:SetScript("OnEvent", function(_, event, who, what)
  if EVENTS[event] then
    herd:Step(EVENTS[event])
  elseif event == "PLAYER_ENTERING_WORLD" then
    herd:Step("comes to " .. (GetZoneText() or "?"))
  elseif event == "PLAYER_LOGIN" then
    started = GetTime()
    pcall(Listen)
  elseif OURS[who or ""] and not find(tostring(what), "TargetUnit", 1, true) then
    -- The game has stopped something that addons may not do in a fight. Often another addon is the reason, so it's only written down. TargetUnit is how a scan finds out that somebody is close, so that's no error.
    herd:Trouble(OURS[who][1], format("%s was stopped by the game", tostring(what)), true)
  end
end)

-- what's too old, or from a version before this one, doesn't help anybody any more
local function Tidy()
  local list = List()

  for index = #list, 1, -1 do
    local one = list[index]
    local mine = type(one) == "table" and herd.addons[one.letter or ""]

    if type(one) ~= "table" or type(one.text) ~= "string" or type(one.at) ~= "number" or time() - one.at > LASTS or mine and one.version and one.version ~= mine.version then
      table.remove(list, index)
    end
  end
end

local waits, tidy = 0, false

frame:SetScript("OnUpdate", function(_, elapsed)
  waits = waits + elapsed

  if waits < 1 then
    return
  end

  waits = 0

  if not tidy and Book() then
    tidy = true
    Tidy()
  end

  if due and GetTime() - due.at > AFTER and GetTime() - notedAt > BETWEEN and not UnitAffectingCombat("player") and not (card and card:IsShown()) then
    local one, book = due.one, Book()

    due = nil

    -- with only half of an update nothing else is to be expected, and there's a window that says what to do
    if not (book and book.quietbugs) and not next(MooSize.half or {}) then
      Note(one)
    end
  end
end)

-- for the settings of an addon: does the note come, and changing that
function herd:Bugs(on)
  local book = Book()

  if book and on ~= nil then
    book.quietbugs = not on and true or nil
  end

  return not (book and book.quietbugs)
end

herd.reports = { Step = herd.Step, Catch = herd.Catch, Trouble = herd.Trouble, Others = herd.Others, Report = herd.Report, Ideas = herd.Ideas, ShowOthers = herd.ShowOthers, Bugs = herd.Bugs }
