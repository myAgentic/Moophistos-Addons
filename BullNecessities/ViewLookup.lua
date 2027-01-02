-- What one sees of looking up players, see Lookup.lua: the question before somebody lets testers do that, one's own answer, the list of who has asked, and the testers' own window.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local Lookup = BN.Lookup
local ceil, concat, date, format, gmatch, max = math.ceil, table.concat, date, string.format, string.gmatch, math.max

local WIDE, HIGH, FOLDED, BAR = 640, 420, 300, 34
local STATES = { turn = "in line", asked = "asking...", off = "not shared", busy = "too soon, try later", fight = "is in a fight, try again later", gone = "isn't online",
  none = "no answer" }
-- the same in one or two words, for the list of names
local SHORT = { turn = "in line", asked = "asking...", off = "not shared", busy = "later", fight = "in a fight", gone = "offline", none = "no answer" }
local LINE, LINES, NAMES = 22, 14, 190  -- rows in the testers' window, and how wide the names are
local ROWS = 9                          -- of the two small lists
local PAD, LEFT = 24, 128               -- the question: room at the sides, and the column of names in it

local window, log, mine, ask

local function Hours(ago)
  return ago < 24 and BN.Speak("%d h ago", ago) or ago < 48 and BN.Tongue("1 day ago") or BN.Speak("%d days ago", math.floor(ago / 24))
end

-- What's known about a player, as rows { name, words, time }. A name that comes again isn't said again, and plain words, they can be copied.
local function Facts(one)
  local told, open = one.told, one.open
  local setup = open.setup
  local list = {}

  local function Add(name, text, ago)
    if text and text ~= "" then
      list[#list + 1] = { name = name, text = text, ago = ago and Hours(ago) or nil, again = list[#list] ~= nil and list[#list].name == name }
    end
  end

  if told then
    Add("Plays", BN.Speak("%s, level %d, gear level %d, %s", BN.Tongue(BN.CLASSES[told.class] or told.class), told.level, told.gear, BN.TormentWord(told.torment)))
  end

  Add("Guild", told and (told.guild ~= "" and told.guild or BN.Tongue("none")) or open.guild)
  Add("Bull Necessities", told and told.version ~= "" and told.version or open.version or open.has == false and BN.Tongue("no") or nil)
  Add("Tradesman Panel", told and told.panel)

  if setup then
    Add("Shared setup", BN.Speak("%s, level %d, gear level %d, %s, prestige %d", BN.Tongue(BN.CLASSES[setup.class] or setup.class), setup.level, setup.gear, BN.TormentWord(setup.torment), setup.prestige), setup.ago)
  end

  Add("Shared builds", concat(open.builds, ", "))

  if told then
    for _, alt in ipairs(told.alts) do
      Add("Other characters", format("%s, %s %d", alt.name, BN.Tongue(BN.CLASSES[alt.class] or alt.class), alt.level))
    end

    for _, build in ipairs(told.builds) do
      Add("Builds", build.on and BN.Speak("%s (follows it)", build.name) or build.name)
    end

    for _, fight in ipairs(told.fights) do
      Add("Fights", format("%s, %s DPS, %s, %s", fight.name, BN.Short(fight.dps), BN.Clock(fight.seconds), BN.TormentWord(fight.torment)), fight.ago)
    end

    for _, sale in ipairs(told.sold) do
      Add("Sold", format("%s%s, %s", sale.count > 1 and sale.count .. " x " or "", sale.name, BN.Bare(BN.Money(sale.copper))), sale.ago)
    end

    for _, empty in ipairs({ { told.alts, "Other characters" }, { told.builds, "Builds" }, { told.fights, "Fights" }, { told.sold, "Sold" } }) do
      Add(empty[2], not empty[1][1] and BN.Tongue("none") or nil)
    end
  end

  return list
end

-- a list of such rows
local function Table(parent, x, y, width, rows)
  return UI.List(parent, x, y, width, rows, LINE, function(row)
    row.name = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 8, -5, 104), "soft")
    row.text = UI.Line(row, "GameFontHighlightSmall", 116, -5, width - 196)
    row.ago = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", width - 76, -5, 60, "RIGHT"), "soft")
  end, function(row, one)
    row.name:SetText(one.again and "" or one.name)
    row.text:SetWidth(one.ago and width - 196 or width - 130)
    BN.Verbatim(row.text, one.text)
    row.ago:SetText(one.ago or "")
  end)
end

-- The player's side

-- What goes out, to whom, for how long, and how it ends. Each line is true only as long as Lookup.Answer() has nothing else in it: whoever changes one of the two changes the other.
local SAYS = {
  { "What goes out" },
  { "This character", "Guild, class, level, gear level, Torment, and the versions of Moophisto's addons" },
  { "Other characters", "Names, classes and levels of those on this realm" },
  { "Builds", "The names of up to 8 of them, and which one you follow" },
  { "Fights", "The last 5 in your fight log, on all characters: target, DPS, length, Torment and when" },
  { "Auction house", "The last 12 things you've sold, on all characters, for how much and when" },
  { "What never goes out", "Your whispers, keys or passwords", sign = "Cross" },
  { "Who, and for how long" },
  { "Who gets it", "Moophisto, and a few players with a tester's pass. Your addon answers by itself each time one of them asks." },
  { "How long", "Until you switch it off. It counts for all your characters." },
  { "Taking it back", "Any time, in Settings with the tick \"Testers may look me up\", or with \"Stop sharing\" under /bull asked. Then nothing more goes out. What a tester has already seen stays with that tester." },
}

local function BuildAsk()
  ask = UI.Popup("BullNecessitiesShare", 480, 400)
  ask.title = UI.Line(ask, "GameFontNormalLarge", PAD, -20, 480 - 2 * PAD)
  ask.title:SetText("Let testers look you up?")
  ask.about = MooSkin.Ink(UI.Label(ask, "GameFontHighlightSmall", PAD, -44, 480 - 2 * PAD), "soft")
  ask.about.airy = true
  ask.about:SetText("It's off now, and it stays off unless you say yes.")
  ask.rows = {}

  for index, one in ipairs(SAYS) do
    local row = { head = not one[2] or one.sign ~= nil }

    row.name = UI.Line(ask, row.head and "GameFontNormal" or "GameFontHighlightSmall", PAD, 0, row.head and 480 - 2 * PAD or LEFT - 8)
    row.name:SetText(one[1])

    if row.head then
      row.hair = ask:CreateTexture(nil, "ARTWORK")
      row.hair:SetHeight(1)
      MooSkin.Hair(row.hair, true)
      MooSkin.Fill(row.hair, "line")

      if one.sign then
        row.sign = MooSkin.Fill(UI.Art(ask, one.sign, PAD, 0, 11, 11), "soft")
        row.name:SetWidth(480 - 2 * PAD - 18)
      end
    else
      MooSkin.Ink(row.name, "soft")
    end

    if one[2] then
      row.text = UI.Label(ask, "GameFontHighlightSmall", PAD + LEFT, 0, 480 - 2 * PAD - LEFT)
      row.text.airy = true
      row.text:SetText(one[2])
    end

    ask.rows[index] = row
  end

  -- what one has to know before anything else, right below the title
  ask.sign = MooSkin.Fill(UI.Art(ask, "Ring", PAD, -46, 13, 13), "warn")
  ask.mark = MooSkin.Ink(UI.Line(ask, "GameFontHighlightSmall", PAD, -46, 14, "CENTER"), "warn")
  ask.mark:SetText("!")
  ask.warn = MooSkin.Ink(UI.Label(ask, "GameFontHighlightSmall", PAD + 18, 0, 480 - 2 * PAD - 18), "warn")
  ask.warn.airy = true
  ask.warn:SetText("Only say yes if everybody may know all of this.")
  ask.look = UI.Button(ask, "See my own answer", PAD, 0, 480 - 2 * PAD, function() Lookup.ShowMine() end, "quiet", 22)
  UI.Tip(ask.look, "See my own answer", "Exactly what a tester would get from this character right now. Only you see it, nothing is sent.")
  -- Both look the same on purpose: this one is the player's own choice, and gold would push.
  ask.no = UI.Button(ask, "No", PAD, 0, 210, function() ask:Hide() end, "plain", 26)
  ask.yes = UI.Button(ask, "Yes, share it", PAD + 222, 0, 210, function()
    ask:Hide()
    Lookup.Set(true)
  end, "plain", 26)
end

-- where everything is depends on how long the words are
local function SeatAsk()
  local y = -46

  local function Put(piece, x, down)
    piece:ClearAllPoints()
    piece:SetPoint("TOPLEFT", x, y - (down or 0))
  end

  Put(ask.warn, PAD + 18)
  y = y - ceil(ask.warn:GetHeight()) - 6
  Put(ask.about, PAD)
  y = y - ceil(ask.about:GetHeight()) - 4

  for _, row in ipairs(ask.rows) do
    if row.head then
      y = y - 8
      Put(row.hair, PAD)
      row.hair:SetWidth(480 - 2 * PAD)
      y = y - 12
      Put(row.name, row.sign and PAD + 18 or PAD)
      y = y - 22

      if row.sign then
        row.sign:ClearAllPoints()
        row.sign:SetPoint("TOPLEFT", PAD, y + 21)
        Put(row.text, PAD)
        y = y - max(13, ceil(row.text:GetHeight())) - 7
      end
    else
      Put(row.name, PAD)
      Put(row.text, PAD + LEFT)
      y = y - max(13, ceil(row.text:GetHeight())) - 7
    end
  end

  y = y - 7
  Put(ask.look, PAD)
  y = y - 34
  Put(ask.no, PAD)
  Put(ask.yes, PAD + 222)
  ask:SetHeight(26 + 20 - y)
end

-- the tick in the settings. A yes has to come after reading what it means, each time.
function Lookup.Want(on)
  if not on then
    Lookup.Set(false)
    return
  elseif not ask then
    BuildAsk()
  end

  SeatAsk()
  ask:Show()
  ask:Raise()
  BN.Changed()
end

-- what a tester would get right now, out of the very same words that would go out
function Lookup.ShowMine()
  if not mine then
    mine = UI.Popup("BullNecessitiesMyAnswer", 560, 68 + ROWS * LINE + 20)
    UI.Line(mine, "GameFontNormalLarge", PAD, -20, 476):SetText("My own answer")
    mine.about = MooSkin.Ink(UI.Line(mine, "GameFontHighlightSmall", PAD, -44, 512), "soft")
    mine.about:SetText("This is all that a tester would get right now. Nothing is sent.")
    mine.list = Table(mine, PAD, -68, 512, ROWS)
    UI.Tip(UI.Button(mine, "x", 560 - 36, -12, 22, function() mine:Hide() end, "quiet", 22), "Close")
  end

  mine.list:Set(Facts({ told = Lookup.Read(Lookup.Answer()), open = { builds = {} } }), "", true)
  mine:Show()
  mine:Raise()
end

local function FillLog()
  local list, on = Lookup.Log(), BN.opt.lookup

  log.sign:SetTexture(BN.ART .. (on and "Tick" or "Lock"))
  MooSkin.Fill(log.sign, on and "good" or "soft")
  log.state:SetText(on and "Testers may look you up, on all your characters." or "You don't share. Testers get nothing.")
  log.switch:Words(on and "Stop sharing" or "Share...")
  log.list:Set(list, "Nobody has asked yet.")
  UI.Show(log.last, list[1])
end

-- /bull asked, or the button in the settings
function Lookup.ShowLog()
  if not log then
    log = UI.Popup("BullNecessitiesAsked", 460, 342)
    UI.Line(log, "GameFontNormalLarge", PAD, -20, 376):SetText("Who has asked about me")
    UI.Tip(UI.Button(log, "x", 460 - 36, -12, 22, function() log:Hide() end, "quiet", 22), "Close")
    log.sign = UI.Art(log, "Tick", PAD, -51, 12, 12, "ARTWORK")
    log.state = UI.Line(log, "GameFontHighlightSmall", PAD + 20, -51, 276)
    log.switch = UI.Button(log, "", 326, -46, 110, function() Lookup.Want(not BN.opt.lookup) end, "quiet", 22)
    UI.Tip(log.switch, function() return BN.opt.lookup and "Stop sharing" or "Share..." end, function()
      return BN.opt.lookup and "Nothing more goes out after that, from any of your characters." or "First you see what would go out and who gets it. Then you decide."
    end)
    log.list = UI.List(log, PAD, -82, 412, ROWS, LINE, function(row)
      row.sign = UI.Art(row, "Tick", 8, -6, 10, 10, "ARTWORK")
      row.name = UI.Line(row, "GameFontHighlightSmall", 26, -5, 120)
      row.got = UI.Line(row, "GameFontHighlightSmall", 150, -5, 132)
      row.at = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 284, -5, 112, "RIGHT"), "soft")
    end, function(row, one)
      row.sign:SetTexture(BN.ART .. (one.got and "Tick" or "Minus"))
      MooSkin.Fill(row.sign, one.got and "good" or "faint")
      BN.Verbatim(row.name, one.name)
      row.got:SetText(one.got and "got an answer" or "got nothing")
      MooSkin.Ink(row.got, one.got and "ink" or "soft")
      row.at:SetText(date("%Y-%m-%d %H:%M", one.at))
    end)
    log.last = MooSkin.Ink(UI.Line(log, "GameFontHighlightSmall", PAD + 212, -303, 200, "RIGHT"), "soft")
    log.last:SetText("The last 50 questions.")
    UI.Button(log, "See my own answer", PAD, -296, 200, function() Lookup.ShowMine() end, "quiet", 26)
  end

  FillLog()
  log:Show()
  log:Raise()
end

-- The testers' window

-- all of them as plain lines, for copying
function Lookup.Text()
  local lines = {}

  for _, one in ipairs(Lookup.List()) do
    lines[#lines + 1] = one.name .. (STATES[one.state] and ": " .. BN.Tongue(STATES[one.state]) or "")

    for _, fact in ipairs(Facts(one)) do
      lines[#lines + 1] = "  " .. BN.Tongue(fact.name) .. ": " .. fact.text .. (fact.ago and ", " .. fact.ago or "")
    end
  end

  return concat(lines, "\n")
end

local function Fill()
  local list = Lookup.List()
  local open, picked = 0, nil

  for _, one in ipairs(list) do
    open = open + ((one.state == "turn" or one.state == "asked") and 1 or 0)
    picked = one.name == window.picked and one or picked
  end

  picked = picked or list[1]
  window.list.selected = picked
  window.list:Set(list, "")
  window.about:SetText(#list == 0 and "" or open > 0 and format("%d players, %d still to come.", #list, open) or BN.Plural(#list, "player"))
  window.copy:Usable(list[1])
  UI.Show(window.names.start, #list == 0)
  UI.Show(window.line, picked)
  UI.Show(window.head, picked)
  UI.Show(window.state, picked)
  UI.Show(window.facts, picked)

  if picked then
    BN.Verbatim(window.head, picked.name)
    window.state:SetText(STATES[picked.state] or "shares with testers")
    window.facts:Set(Facts(picked), picked.state == "off" and "This player hasn't said yes, so there's nothing more to see." or "Nothing is known yet.", window.shows ~= picked.name)
    window.shows = picked.name
  end
end

-- a click on a name
function Lookup.Pick(name)
  window.picked = name
  Fill()
end

local function Ask(names)
  local _, over = Lookup.Ask(names)

  if over > 0 then
    BN.Say("Only %d players at once. %d are left out.", Lookup.MOST, over)
  end

  Fill()
end

local function Typed(text)
  local names = {}

  for name in gmatch(text or "", "[^%s,;]+") do
    names[#names + 1] = name
  end

  return names
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesLookup", UIParent)
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  MooSkin.Fill(UI.Soft(window, nil, 10), "ground")
  UI.Edge(window, 0.75)
  UI.Place(window, "lookup", 0, -20)
  UI.Drag(window, "lookup")
  UI.Escape("BullNecessitiesLookup")

  local body = UI.Body(window)

  UI.Moo(window, 12, 6, -4, 26)
  UI.Line(window, "GameFontNormal", 38, -11, 240):SetText("Look up players")

  local close = UI.Button(window, "", 0, 0, 20, function() window:Hide() end, "quiet", 20)

  UI.Corner(close, -7, -7)
  UI.Tip(close, "Close")
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"), "soft")
  UI.Fold(window, FOLDED, BAR, -31, -7, 20)
  window.names = UI.Input(body, 12, -42, 236, 500, "Names: Moobert, Moolissa", nil, function(text) Ask(Typed(text)) end)
  UI.Button(body, "Ask", 256, -41, 64, function() Ask(Typed(window.names:GetText())) end, "main", 22)
  UI.Tip(UI.Button(body, "Group", 336, -41, 64, function() Ask(Lookup.Names("group")) end, "quiet", 22), "Group", "Everybody in your group or raid.")
  UI.Tip(UI.Button(body, "Guild", 406, -41, 64, function() Ask(Lookup.Names("guild")) end, "quiet", 22), "Guild", "Everybody in your guild who's online and has Bull Necessities.")
  UI.Tip(UI.Button(body, "Online", 476, -41, 64, function() Ask(Lookup.Names("here")) end, "quiet", 22), "Online", "Players who are online and have told their setup since you've logged in.")
  window.copy = UI.Button(body, "Copy", 564, -41, 64, function() UI.CodeBox("Copy these lines", "Ctrl+C copies all of them.", Lookup.Text()) end, "quiet", 22)

  local wide = WIDE - 24 - NAMES - 16

  window.about = MooSkin.Ink(UI.Line(body, "GameFontHighlightSmall", 20, -78, NAMES - 8), "soft")
  window.list = UI.List(body, 12, -98, NAMES, LINES, LINE, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 8, -5, 92)
    row.state = MooSkin.Ink(UI.Line(row, "GameFontHighlightSmall", 102, -5, 72, "RIGHT"), "soft")
  end, function(row, one)
    BN.Verbatim(row.name, one.name)
    row.state:SetText(SHORT[one.state] or "answered")
  end, function(one) Lookup.Pick(one.name) end)
  window.head = UI.Line(body, "GameFontNormalLarge", 12 + NAMES + 24, -76, 150)
  window.state = MooSkin.Ink(UI.Line(body, "GameFontHighlightSmall", 12 + NAMES + 178, -79, wide - 170, "RIGHT"), "soft")
  window.facts = Table(body, 12 + NAMES + 16, -98, wide, LINES)
  window.names.start = MooSkin.Ink(UI.Label(body, "GameFontHighlightSmall", 120, -200, WIDE - 240, "CENTER"), "soft")
  window.names.start:SetText("Write names with a comma between them, or take one of the buttons. Who hasn't said yes shows as \"not shared\".")

  local line = body:CreateTexture(nil, "ARTWORK")

  window.line = line
  line:SetPoint("TOPLEFT", 12 + NAMES + 8, -76)
  line:SetWidth(1)
  line:SetHeight(HIGH - 88)
  MooSkin.Hair(line)
  MooSkin.Fill(line, "line")
end

-- /bull lookup and names, or the menu of a name
function Lookup.Toggle(text)
  if not Lookup.May() then
    BN.Say("That takes a pass for testers, and only Moophisto gives one.")
    return
  elseif not window then
    Build()
  end

  local names = Typed(text)

  if not names[1] and window:IsShown() and not window.folded then
    window:Hide()
    return
  end

  window:Show()
  window:Fold(false)

  if names[1] then
    window.names:Write(concat(names, ", "))
    Ask(names)
  else
    Fill()
  end
end

-- /bull pass: Moophisto gives one to somebody, and a tester can paste his
function Lookup.Pass(text)
  text = strtrim(text or "")

  if BN.Bell.CanRing() and text ~= "" and #text < 30 then
    if not Lookup.Give(text, function(pass)
      if pass then
        UI.CodeBox("The pass is ready", BN.Speak("%s has it now if that character is online. Otherwise send this: /bull pass and then the letters. It's good for four weeks, and only for that character.", text), pass)
      else
        BN.Say("That didn't work. Try it once more.")
      end
    end) then
      BN.Say("That isn't the name of a character.")
    end
  elseif text ~= "" and Lookup.Take(text) then
    BN.Say("The pass is good. /bull lookup opens the window.")
  else
    BN.Say(text == "" and "Put the name of a character behind it, or the letters of a pass." or "That pass isn't for this character, or it's over.")
  end
end

BN.View(function()
  if window and window:IsShown() and not window.folded then
    Fill()
  end

  if log and log:IsShown() then
    FillLog()
  end
end)
