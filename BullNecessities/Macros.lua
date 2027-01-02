-- Macros for others. "[Macro: Charge #K7F3QM]" goes into the chat as plain words, and whoever has this addon sees a link, see Links.lua. A click on it brings the macro, and shows all of its text first. What
-- runs code is marked, and nobody ever gets a macro without a click. For players without this addon its text can go into the line instead.
-- A build has some, too: those on the action bars of whoever shares it, with nothing in them but skills of his class, and only after he has said yes to the list. They travel in its code, and whoever
-- follows it reads them and takes the ones he wants.

local _, BN = ...

local UI, Links = BN.UI, BN.Links
local byte, char, find, format, gsub, lower, match, sub, upper = string.byte, string.char, string.find, string.format, string.gsub, string.lower, string.match, string.sub, string.upper
local ceil, max, min = math.ceil, math.max, math.min

local ACCOUNT, OWN = 36, 18             -- the game's places: for all characters, and for this one
local LETTERS, LONG = 16, 255           -- of a name, and of a text
local BLANK = "Interface\\Icons\\INV_Misc_QuestionMark"
local TAG = "MAC1~"
local RED = "|cffff5548"
local WIDE, LIST, ROWS, HIGH = 440, 178, 12, 21
local MOST, ROOM = 12, 3900              -- macros in a build, and letters of its whole code. Share.lua sends 4000 at most.

local Macros = {}

BN.Macros = Macros

local pick, card, shelf                 -- the window with your macros, the one with a macro of somebody else, and the one with those of a build
local chosen                            -- the one that's picked in the first one

-- Your macros as they are right now: { name, icon, body, own = only for this character, index }
function Macros.List()
  local list = {}
  local all, mine = GetNumMacros()

  for place = 1, (all or 0) + (mine or 0) do
    local own = place > all
    local index = own and ACCOUNT + place - all or place
    local name, icon, body = GetMacroInfo(index)

    if name and type(body) == "string" and strtrim(body) ~= "" then
      list[#list + 1] = { name = name, icon = icon or BLANK, body = body, own = own, index = index }
    end
  end

  return list
end

-- Out and back again. Everything that isn't a letter, a number or an ordinary sign goes as its number, so nothing on the way can mistake it for something else.
local function Pack(text)
  return (gsub(text, "[^%w _%.,:/=%(%)@#'%-%+%*!%?]", function(letter) return format("%%%02X", byte(letter)) end))
end

local function Unpack(text)
  return (gsub(text, "%%(%x%x)", function(two) return char(tonumber(two, 16)) end))
end

function Macros.Code(one)
  return TAG .. Pack(one.icon or BLANK) .. "~" .. Pack(one.name) .. "~" .. Pack(one.body)
end

-- What's in such a code, or nil. It comes from somebody else, so only what the game itself would take gets through.
function Macros.Read(code)
  local icon, name, body = match(code or "", "^" .. TAG .. "([^~]*)~([^~]*)~([^~]*)$")

  if not name then
    return nil
  end

  return Macros.Clean(Unpack(icon), Unpack(name), Unpack(body))
end

-- One that the game would take, or nil
function Macros.Clean(icon, name, body)
  if type(icon) ~= "string" or type(name) ~= "string" or type(body) ~= "string" then
    return nil
  end

  name, body = strtrim((gsub(name, "[%c|]", ""))), gsub(gsub(body, "\r\n?", "\n"), "[%z\1-\9\11-\31]", "")

  if name == "" or #name > LETTERS * 3 or #body > LONG or strtrim(body) == "" then
    return nil
  end

  return { name = name, icon = match(icon, "^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\[%w_%-%.' ]+$") or BLANK, body = body }
end

-- The macros of a build. Its code gets copied into chats and websites, so what those change or swallow goes as a number, too, and a space is a plus: "icon;name;text,icon;name;text"

local ICONS = "Interface\\Icons\\"

local function Tight(text)
  return (gsub(gsub(text, "[^%w %./=%-%[%]!%?]", function(letter) return format("%%%02X", byte(letter)) end), " ", "+"))
end

local function Loose(text)
  return Unpack((gsub(text, "%+", " ")))
end

-- long: so many letters the rest of the build has already
function Macros.Write(list, long)
  local parts = {}

  for _, one in ipairs(list or {}) do
    local icon = lower(sub(one.icon, 1, #ICONS)) == lower(ICONS) and sub(one.icon, #ICONS + 1) or ""
    local text = Tight(icon) .. ";" .. Tight(one.name) .. ";" .. Tight(one.body)

    if long + #text + 1 > ROOM then
      break
    end

    parts[#parts + 1], long = text, long + #text + 1
  end

  return table.concat(parts, ",")
end

function Macros.ReadAll(text)
  local list = {}

  -- what stands behind the code in the same line isn't a part of it
  for icon, name, body in string.gmatch(match(text or "", "^[%w%+%./=%-%[%]!%?%%;,]*"), "([^;,]*);([^;,]*);([^;,]*)") do
    list[#list + 1] = { icon = ICONS .. Loose(icon), name = Loose(name), body = Loose(body) }
  end

  return Macros.Mend(list)
end

-- brings the macros of a build into order, or returns nil when there are none
function Macros.Mend(list)
  local good = {}

  for _, one in ipairs(type(list) == "table" and list or {}) do
    local clean = type(one) == "table" and Macros.Clean(one.icon, one.name, one.body)

    if clean and #good < MOST and Macros.Skills(clean.body) then
      good[#good + 1] = clean
    end
  end

  return good[1] and good or nil
end

-- The words of a command, in the language of the game, too: /run and /script are the same one
local function Commands(name)
  local list, index = {}, 1

  while type(_G["SLASH_" .. name .. index]) == "string" do
    list[lower(_G["SLASH_" .. name .. index])] = true
    index = index + 1
  end

  return list
end

-- Does this line do something that one can't see from its words? /run runs a program, /console changes the game's settings, and /click can press Yes for you.
local function Hidden(line)
  local word, rest = match(line, "^%s*(/%S+)%s*(.*)$")

  if not word then
    return false
  end

  word = lower(word)

  if word == "/run" or word == "/script" or word == "/console" or word == "/dump" or Commands("SCRIPT")[word] or Commands("CONSOLE")[word] then
    return true
  end

  return (word == "/click" or Commands("CLICK")[word]) and (find(rest, "StaticPopup", 1, true) or find(rest, "SendMail", 1, true) or find(rest, "TradeFrame", 1, true)) ~= nil
end

-- Which macros may go along with a build: those that only use skills. What each command takes: "cast" a skill, "turns" several of them, "skill" one that isn't cast, and "alone" nothing but an if.
local TAKES = { CAST = "cast", USE = "cast", CASTRANDOM = "turns", USERANDOM = "turns", CASTSEQUENCE = "turns", CANCELAURA = "skill", STARTATTACK = "alone", STOPATTACK = "alone", STOPCASTING = "alone", STOPMACRO = "alone",
  CANCELFORM = "alone", DISMOUNT = "alone", PET_ATTACK = "alone", PET_FOLLOW = "alone", TARGET_NEAREST_ENEMY = "alone", TARGET_LAST_TARGET = "alone", CLEARTARGET = "alone", FOCUS = "alone", CLEARFOCUS = "alone" }
local ENGLISH = { PET_ATTACK = "/petattack", PET_FOLLOW = "/petfollow", TARGET_NEAREST_ENEMY = "/targetenemy", TARGET_LAST_TARGET = "/targetlasttarget" }
local UNITS = { [""] = true, player = true, pet = true, focus = true, mouseover = true, vehicle = true }
local takes

local function Takes(command)
  if not takes then
    takes = {}

    for name, kind in pairs(TAKES) do
      takes[ENGLISH[name] or "/" .. lower(name)] = kind

      for word in pairs(Commands(name)) do
        takes[word] = kind
      end
    end
  end

  return takes[command]
end

-- no names of players in the brackets
local function Nobody(inside)
  for word in string.gmatch(lower(inside), "[^,]+") do
    word = strtrim(word)

    local unit = match(word, "^@(.*)$") or match(word, "^target%s*=%s*(.*)$")

    while unit and sub(unit, -6) == "target" do
      unit = sub(unit, 1, -7)
    end

    if unit and not UNITS[unit] and not match(unit, "^party%d$") and not match(unit, "^partypet%d$") and not match(unit, "^raid%d%d?$") and not match(unit, "^raidpet%d%d?$") and not match(unit, "^arena%d$") and
      not match(unit, "^boss%d$") then
      return false
    end
  end

  return true
end

-- The skills that a macro uses, in small letters, or nil when there's anything else in it: items, chat, code, somebody's name, or no skill at all
function Macros.Skills(body)
  local skills, casts = {}, false

  for line in string.gmatch(body .. "\n", "([^\n]*)\n") do
    line = strtrim(line)

    local command, rest = match(line, "^(/%S+)%s*(.*)$")
    local kind = command and Takes(lower(command))

    if line ~= "" and not match(lower(line), "^#show") and not kind then
      return nil
    end

    for clause in string.gmatch((kind and rest or "") .. ";", "([^;]*);") do
      local inside, after = match(clause, "^%s*%[([^%]]*)%](.*)$")

      while inside do
        if not Nobody(inside) then
          return nil
        end

        clause = after
        inside, after = match(clause, "^%s*%[([^%]]*)%](.*)$")
      end

      clause = strtrim(clause)

      if kind == "alone" and clause ~= "" then
        return nil
      elseif kind == "turns" then
        clause = gsub(clause, "^[Rr][Ee][Ss][Ee][Tt]=%S+%s*", "")
      end

      for word in string.gmatch(clause, kind == "turns" and "[^,]+" or ".+") do
        word = gsub(gsub(strtrim(word), "^!%s*", ""), "%s*%(%)$", "")

        if tonumber(word) or match(word, "^%d+%s+%d+$") or match(lower(word), "^item:") then
          return nil
        elseif word ~= "" then
          skills[#skills + 1], casts = lower(word), casts or kind ~= "skill"
        end
      end
    end
  end

  return casts and skills or nil
end

-- the skills of your class that you have, and those of your pet. The first page of the book has what everybody can have: races, professions, mounts.
local function Book()
  local book = {}

  for tab = 2, GetNumSpellTabs() or 0 do
    local _, _, offset, count = GetSpellTabInfo(tab)

    for slot = (offset or 0) + 1, (offset or 0) + (count or 0) do
      book[lower(GetSpellName(slot, "spell") or "")] = true
    end
  end

  for slot = 1, tonumber((HasPetSpells and HasPetSpells())) or 0 do
    book[lower(GetSpellName(slot, "pet") or "")] = true
  end

  return book
end

-- Those of your macros that go along with a build: on the action bars that you have right now, and with nothing in them but skills of your class. In the order of the bars.
function Macros.Fitting()
  local list, seen, places, book = {}, {}, {}, Book()

  for _, one in ipairs(Macros.List()) do
    places[one.index] = one
  end

  for slot = 1, 120 do
    local kind, index = GetActionInfo(slot)
    local one = kind == "macro" and places[index] or nil
    local skills = one and not seen[index] and Macros.Skills(one.body)

    if one then
      seen[index] = true
    end

    for _, name in ipairs(skills or {}) do
      -- "Frostbolt(Rank 4)" is Frostbolt, and "Faerie Fire (Feral)" is its whole name
      if not book[name] and not book[gsub(name, "%s*%([^%(%)]*%)$", "")] then
        skills = nil
        break
      end
    end

    if skills then
      list[#list + 1] = Macros.Clean(one.icon, one.name, one.body)
    end
  end

  return list
end

-- the lines of a macro that do that
function Macros.Hides(body)
  local list = {}

  for line in string.gmatch(body .. "\n", "([^\n]*)\n") do
    if Hidden(line) then
      list[#list + 1] = line
    end
  end

  return list
end

-- the words for the chat, and it's kept for whoever clicks on them
function Macros.Text(one)
  return format("[Macro: %s #%s]", gsub(one.name, "[%[%]#|]", ""), Links.Keep(Macros.Code(one)))
end

-- and for those without this addon: its text in one line. Every command begins with its own stroke, so one sees where the next one starts.
function Macros.Plain(one)
  return format("Macro \"%s\": %s", one.name, (gsub(gsub(strtrim(one.body), "|", "||"), "%s*\n%s*", " ")))
end

-- the number of its picture. With #showtooltip in front the game takes the one of the spell, and that's the question mark.
local function Picture(one)
  local icon = not find(lower(one.body), "^%s*#show") and lower(one.icon) or lower(BLANK)

  for index = 1, GetNumMacroIcons() or 0 do
    if lower(GetMacroIconInfo(index) or "") == icon then
      return index
    end
  end

  return 1
end

-- how many places are taken: for all characters, or only for this one
function Macros.Places(own)
  local all, mine = GetNumMacros()

  return own and (mine or 0) or all or 0, own and OWN or ACCOUNT
end

-- Makes it one of yours, and puts it onto the mouse, so that it can go on a bar right away. Returns false and why not.
function Macros.Add(one, own)
  if UnitAffectingCombat("player") then
    return false, "Not in a fight. The game doesn't allow it."
  end

  for _, have in ipairs(Macros.List()) do
    if have.body == one.body and (have.name == one.name or sub(have.name, 1, #have.name - 1) == sub(one.name, 1, LETTERS - 1)) then
      PickupMacro(have.index)

      return true, BN.Speak("You have this one already: %s. It hangs on your mouse now, drop it on an action bar.", have.name)
    end
  end

  local taken, places = Macros.Places(own)

  if taken >= places then
    return false, own and "All 18 places for this character are taken. Delete a macro with /macro, or add it for all characters." or
      "All 36 places for all characters are taken. Delete a macro with /macro, or add it only for this one."
  end

  -- two with the same name would mix up the game
  local name, number = one.name, 2

  while GetMacroIndexByName(name) ~= 0 and number < 10 do
    name, number = sub(one.name, 1, LETTERS - 1) .. number, number + 1
  end

  local index = CreateMacro(name, Picture(one), one.body, own and 1 or nil)

  if not index or index == 0 then
    return false, "The game didn't take it."
  end

  if type(_G.MacroFrame) == "table" and _G.MacroFrame:IsShown() and type(_G.MacroFrame_Update) == "function" then
    BN.Call(_G.MacroFrame_Update)
  end

  PickupMacro(index)

  return true, BN.Speak("Added: %s. It hangs on your mouse now, drop it on an action bar.", name)
end

local function Cross(popup)
  local close = UI.Button(popup, "", WIDE - 31, -11, 20, function() popup:Hide() end, "quiet", 20)

  UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
end

-- its text the way it's shown: what runs code is in red
local function Painted(one)
  local lines = {}

  for line in string.gmatch(one.body .. "\n", "([^\n]*)\n") do
    lines[#lines + 1] = (Hidden(line) and RED or find(line, "^%s*#") and UI.GREY or "|cfff4eddc") .. gsub(line, "|", "||") .. "|r"
  end

  return table.concat(lines, "\n")
end

-- A macro of somebody else

-- window: where it stands, and who has sent it, when that's known
local function Take(window, one, own, from)
  local function Go()
    local ok, words = Macros.Add(one, own)

    window.state:SetText((ok and UI.GREEN or UI.EMBER) .. BN.Tongue(words) .. "|r")
    window:Look(true)
  end

  if #Macros.Hides(one.body) == 0 then
    return Go()
  end

  UI.Ask({ false, "This macro runs code" }, BN.Speak("The red lines are a little program, and it can do things that you don't see, like mailing or deleting something. Only add it when you trust %s and know what it does.",
    from ~= "" and from or BN.Tongue("whoever has sent it")), "Add it all the same", Go, "Better not", true)
end

local function Card()
  card = UI.Popup("BullNecessitiesMacro", WIDE, 260)
  card.title = UI.Line(card, "GameFontNormal", 18, -16, WIDE - 60)
  Cross(card)
  card.icon = UI.Icon(card, 18, -42, 34)
  card.name = UI.Line(card, "GameFontNormalLarge", 62, -42, WIDE - 80)
  card.about = UI.Line(card, "GameFontHighlightSmall", 62, -62, WIDE - 290)
  card.about:SetTextColor(0.72, 0.67, 0.74)
  card.back = UI.Box(card, 18, -86, WIDE - 36, 90)
  card.text = UI.Label(card.back, "GameFontHighlightSmall", 10, -8, WIDE - 56)
  card.state = UI.Label(card, "GameFontHighlightSmall", 18, 0, WIDE - 36)
  card.all = UI.Button(card, "", 18, 0, 198, function() Take(card, card.one, false, card.from) end, "main", 24)
  card.own = UI.Button(card, "", 224, 0, 198, function() Take(card, card.one, true, card.from) end, "plain", 24)
  card.maker = UI.Button(card, "Look at it in the Macro Maker", WIDE - 218, -57, 200, function()
    BN.Maker.OpenText(card.one)
    card:Hide()
  end, "quiet", 20)
  UI.Tip(card.maker, "Look at it in the Macro Maker", "As lines with skills and their \"if\", or as its text when they can't say it. There you can change it before you take it.")
  UI.Tip(card.all, "Add it for all characters", "It becomes one of your macros and hangs on your mouse, so that you can drop it on an action bar. The game has 36 places for these.")
  UI.Tip(card.own, "Add it only for this one", "The same, only for the character that you're playing. The game has 18 places for these.")

  function card:Look()
    for button, own in pairs({ [self.all] = false, [self.own] = true }) do
      local taken, places = Macros.Places(own)

      button:Words(BN.Speak(own and "Add for this one (%d of %d)" or "Add for all (%d of %d)", taken, places))
    end

    -- everything has its place below the text, however long that is
    local high = ceil(self.text:GetHeight()) + 16

    self.back:SetHeight(high)
    self.state:ClearAllPoints()
    self.state:SetPoint("TOPLEFT", 18, -86 - high - 8)

    local low = -86 - high - 8 - max(14, ceil(self.state:GetHeight())) - 8

    self.all:ClearAllPoints()
    self.all:SetPoint("TOPLEFT", 18, low)
    self.own:ClearAllPoints()
    self.own:SetPoint("TOPLEFT", 224, low)
    self:SetHeight(-low + 24 + 16)
  end
end

-- one: as Macros.Read gives it. from: who has sent it, or ""
function Macros.Show(one, from)
  if not card then
    Card()
  end

  from = from or ""
  card.one, card.from = one, from

  local hides = #Macros.Hides(one.body)

  -- what runs code only gets in through the question of the buttons below
  UI.Show(card.maker, BN.Switch.May("maker") and hides == 0)
  card.title:SetText(from ~= "" and BN.Speak("A macro from %s", from) or "A macro")
  card.icon:SetTexture(one.icon)
  BN.Verbatim(card.name, one.name)
  card.about:SetText(BN.Speak("%d of 255 letters", #one.body))
  BN.Verbatim(card.text, Painted(one))
  card.state:SetText(hides > 0 and RED .. BN.Tongue("The red lines run code. Only add it when you trust who it's from.") .. "|r" or "Read it first. Nothing is added without your click.")
  card:Show()
  card:Look()
end

-- Those of a build

-- is it in this list already?
local function Within(list, one)
  for index, other in ipairs(list or {}) do
    if other.name == one.name and other.body == one.body then
      return index
    end
  end
end

-- one of the builds in your own list, so you can change it
local function Yours(build)
  return build ~= nil and BN.BuildById(build.id) == build
end

-- does one of your macros have this text?
local function Owned(one)
  for _, have in ipairs(Macros.List()) do
    if have.body == one.body then
      return true
    end
  end

  return false
end

local function Altered(build)
  local guess, from = build.guess, build.from

  BN.Touch(build)
  -- the rest of it is still what it was
  build.guess, build.from = guess, from
end

-- Is it a build of this character's, so that his macros belong to it? One that somebody else has made keeps the ones that it came with.
local function Own(build)
  return Yours(build) and build.class == BN.class and (not build.by or build.by == "" or build.by == BN.name)
end

local function Key(one)
  return Links.Sign(one.name .. "~" .. one.body)
end

local function Keys(list)
  local keys = {}

  for index, one in ipairs(list) do
    keys[index] = Key(one)
  end

  table.sort(keys)

  return table.concat(keys)
end

-- do all of these fit into the code of this build?
local function Fits(build, list)
  local one = BN.Copy(build)

  one.macros = list

  return #list <= MOST and #(BN.ReadBuild(BN.BuildCode(one)).macros or {}) == #list
end

function Macros.Out(build, one)
  local index = Within(build.macros, one)

  if index then
    table.remove(build.macros, index)
    build.macros = build.macros[1] and build.macros or nil
    Altered(build)
  end
end

-- the ones that go along, as they're chosen right now
local function Along(extra)
  local list = {}

  for _, one in ipairs(shelf.items) do
    if one.along or one == extra then
      list[#list + 1] = { name = one.name, icon = one.icon, body = one.body }
    end
  end

  return list
end

-- the list, the one that's picked and its text
local function Fill(list, empty)
  local now

  for _, one in ipairs(list) do
    if one.name and shelf.one and one.name == shelf.one.name and one.body == shelf.one.body then
      now = one
    end
  end

  now = now or list[2]
  shelf.one, shelf.list.selected = now, now
  shelf.list:Set(list, empty)
  UI.Show(shelf.icon, now)
  shelf.icon:SetTexture(now and now.icon or BLANK)
  BN.Verbatim(shelf.name, now and now.name or "")
  BN.Verbatim(shelf.text, now and Painted(now) or "")

  return now
end

-- before a build goes out: which ones go along
local function Choosing(kept)
  local list = {}

  for _, along in ipairs({ true, false }) do
    local first = true

    for _, one in ipairs(shelf.items) do
      if one.along == along then
        if first then
          list[#list + 1], first = { words = along and "These go along" or "These stay here" }, false
        end

        list[#list + 1] = one
      end
    end
  end

  local now, count = Fill(list, "None of your macros fits. Only those count that are on your action bars and use nothing but skills of your class."), #Along()

  UI.Show(shelf.yes, count > 0)
  UI.Show(shelf.none, now)
  UI.Show(shelf.flip, now)
  shelf.yes:Words(not shelf.run and "Save" or BN.Speak(count == 1 and "Share with %d macro" or "Share with %d macros", count))
  shelf.flip:Words(now and now.along and "Leave this one out" or "Take this one along")

  if not kept then
    shelf.state:SetText(now and "From your action bars, with nothing but skills of your class. Whoever gets the build can read these macros and take them over." or "")
  end
end

-- the macros that a build has
local function Looking(kept)
  local build, list = shelf.build, {}

  for index, one in ipairs(build.macros or {}) do
    list[1] = { words = "In this build" }
    list[index + 1] = { name = one.name, icon = one.icon, body = one.body }
  end

  local now = Fill(list, "No macros in it.")

  for button, own in pairs({ [shelf.all] = false, [shelf.own] = true }) do
    local taken, places = Macros.Places(own)

    UI.Show(button, now and (not own or build.class == BN.class))
    button:Words(BN.Speak(own and "Add for this one (%d of %d)" or "Add for all (%d of %d)", taken, places))
  end

  UI.Show(shelf.out, now and Yours(build))

  if not kept then
    shelf.state:SetText(not now and "" or Owned(now) and UI.GREEN .. BN.Tongue("You have this one already.") .. "|r" or "Read it first. Nothing is added without your click.")
  end
end

local function Arrange(kept)
  -- deleted meanwhile
  if shelf.yours and not Yours(shelf.build) then
    shelf:Hide()
    return
  end

  for _, name in ipairs({ "yes", "none", "flip", "all", "own", "out" }) do
    UI.Show(shelf[name], false)
  end

  if shelf.items then
    Choosing(kept)
  else
    Looking(kept)
  end
end

-- what has been decided about them stays with the build
local function Decide(list)
  local build, run = shelf.build, shelf.run
  local before = Keys(build.macros or {})

  if not Yours(build) then
    shelf:Hide()
    return
  end

  build.macrosleft = {}

  for _, one in ipairs(shelf.items) do
    if not Within(list, one) and not one.full then
      build.macrosleft[Key(one)] = true
    end
  end

  build.macros, build.macrosof = list[1] and list or nil, Keys(shelf.items)
  shelf:Hide()

  if Keys(list) ~= before then
    Altered(build)
  end

  if run then
    run()
  end
end

local function Shelf()
  local x, low = LIST + 28, -48 - ROWS * HIGH

  shelf = UI.Popup("BullNecessitiesBuildMacros", WIDE, 62 + ROWS * HIGH + 96)
  shelf.Look = function(_, kept) Arrange(kept) end
  shelf.title = UI.Line(shelf, "GameFontNormal", 18, -16, WIDE - 60)
  Cross(shelf)
  shelf.box = UI.Box(shelf, 18, -40, LIST, ROWS * HIGH + 2)
  shelf.list = UI.List(shelf.box, 1, -1, LIST - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, LIST - 46)
    row.words = UI.Line(row, "GameFontNormalSmall", 6, -6, LIST - 20)
  end, function(row, item)
    UI.Show(row.icon, item.name)
    row.icon:SetTexture(item.icon)
    BN.Verbatim(row.name, item.name or "")
    row.words:SetText(item.words or "")
  end, function(item)
    if item.name then
      shelf.one = item
      Arrange()
    end
  end)
  shelf.back = UI.Box(shelf, x, -40, WIDE - x - 18, ROWS * HIGH + 2)
  shelf.icon = UI.Icon(shelf.back, 10, -10, 26)
  shelf.name = UI.Line(shelf.back, "GameFontNormal", 44, -16, WIDE - x - 76)
  shelf.text = UI.Label(shelf.back, "GameFontHighlightSmall", 10, -44, WIDE - x - 38)
  shelf.all = UI.Button(shelf, "", 18, low, 198, function() Take(shelf, shelf.one, false, "") end, "main", 24)
  shelf.own = UI.Button(shelf, "", 224, low, 198, function() Take(shelf, shelf.one, true, "") end, "plain", 24)
  UI.Tip(shelf.all, "Add it for all characters", "It becomes one of your macros and hangs on your mouse, so that you can drop it on an action bar. The game has 36 places for these.")
  UI.Tip(shelf.own, "Add it only for this one", "The same, only for the character that you're playing. The game has 18 places for these.")
  shelf.yes = UI.Button(shelf, "", 18, low, 198, function() Decide(Along()) end, "main", 24)
  shelf.none = UI.Button(shelf, "Without macros", 224, low, 198, function() Decide({}) end, "plain", 24)
  shelf.flip = UI.Button(shelf, "", 224, low - 30, 198, function()
    local one = shelf.one

    if not one.along and not Fits(shelf.build, Along(one)) then
      shelf.state:SetText(UI.EMBER .. BN.Tongue("The code of the build has no room for one more.") .. "|r")
      return
    end

    one.along, one.full = not one.along, nil
    Arrange()
  end, "quiet", 20)
  shelf.out = UI.Button(shelf, "Take it out of the build", 224, low - 30, 198, function()
    Macros.Out(shelf.build, shelf.one)
    Arrange()
  end, "quiet", 20)
  UI.Tip(shelf.out, "Take it out of the build", "Only the build loses it. Your own macros stay as they are.")
  shelf.state = UI.Label(shelf, "GameFontHighlightSmall", 18, low - 56, WIDE - 36)
  shelf.state:SetTextColor(0.72, 0.67, 0.74)
end

local function Open(build, items, run)
  if not shelf then
    Shelf()
  end

  shelf.build, shelf.yours, shelf.one, shelf.items, shelf.run = build, Yours(build), nil, items, run
  shelf.title:SetText(BN.Speak("Macros of %s", (gsub(build.name, "|", ""))))
  shelf:Show()
  Arrange()
end

-- The question before a build goes out. Everything that fits goes along, unless it was left out the last time. run(): what comes after the answer.
local function Choose(build, fitting, run)
  local left = type(build.macrosleft) == "table" and build.macrosleft or {}

  Open(build, {}, run)

  for _, one in ipairs(fitting) do
    shelf.items[#shelf.items + 1] = one
    one.along = false

    if not left[Key(one)] then
      one.along = Fits(build, Along(one))
      one.full = not one.along or nil
    end
  end

  Arrange()
end

-- Before a build goes out, as a code, as a link or to everybody: asks which macros go along, and asks again only when there are others on the bars. Closing the window shares nothing.
function Macros.Before(build, run)
  local fitting = Own(build) and Macros.Fitting() or {}

  if not fitting[1] or build.macrosof == Keys(fitting) then
    return run()
  end

  Choose(build, fitting, run)
end

-- is there something to see or to choose?
function Macros.Has(build)
  return build.macros ~= nil or Own(build)
end

-- opens the window with the macros of a build, and the same button once more closes it
function Macros.Toggle(build)
  if shelf and shelf:IsShown() and shelf.build == build then
    shelf:Hide()
    return
  end

  local fitting = Own(build) and Macros.Fitting() or {}

  -- at level 1 most skills are gone, and then the ones that it has stay
  if Own(build) and (fitting[1] or not build.macros) then
    Choose(build, fitting)
  else
    Open(build)
  end
end

-- Somebody follows a build that he has from others: what it brings along. Nothing of it is added before he clicks.
function Macros.Came(build)
  if build.macros then
    BN.Say("%s brings %s along. Read them, and add the ones you want.", build.name, BN.Plural(#build.macros, "macro"))
    Open(build)
  end
end

-- Yours, to pick one for the chat

local function Partner()
  local key = BN.ChatPartner and BN.ChatPartner()

  if key and BN.Meet.Has(key) == false then
    return key
  end
end

local function Look()
  local list, before = {}, nil

  for _, one in ipairs(Macros.List()) do
    if one.own ~= before then
      before = one.own
      list[#list + 1] = { words = one.own and "Only this character" or "All characters" }
    end

    list[#list + 1] = one
  end

  -- the one that's picked, also after something has changed
  local now

  for _, one in ipairs(list) do
    if one.name and chosen and one.name == chosen.name and one.body == chosen.body then
      now = one
    end
  end

  chosen = now or list[2]
  pick.list.selected = chosen
  pick.list:Set(list, "You have no macros yet. /macro is the game's window for them.")

  UI.Show(pick.icon, chosen)
  pick.icon:SetTexture(chosen and chosen.icon or BLANK)
  BN.Verbatim(pick.name, chosen and chosen.name or "")
  BN.Verbatim(pick.text, chosen and Painted(chosen) or "")

  local without = Partner()

  pick.link:SetAlpha(chosen and 1 or 0.4)
  pick.plain:SetAlpha(chosen and 1 or 0.4)
  pick.note:SetText(without and UI.GOLD .. BN.Speak("%s doesn't have this addon, so take the text.", without) .. "|r" or "The link is for players with this addon, they add it with one click. The text is for everybody.")
end

local function Pick()
  pick = UI.Popup("BullNecessitiesMacros", WIDE, 62 + ROWS * HIGH + 66)
  UI.Line(pick, "GameFontNormal", 18, -16, WIDE - 60):SetText("Share a macro")
  Cross(pick)
  pick.box = UI.Box(pick, 18, -40, LIST, ROWS * HIGH + 2)
  pick.list = UI.List(pick.box, 1, -1, LIST - 2, ROWS, HIGH, function(row)
    row.icon = UI.Icon(row, 6, -2, 17)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, LIST - 46)
    row.words = UI.Line(row, "GameFontNormalSmall", 6, -6, LIST - 20)
  end, function(row, item)
    UI.Show(row.icon, item.name)
    row.icon:SetTexture(item.icon)
    BN.Verbatim(row.name, item.name or "")
    row.words:SetText(item.words or "")
  end, function(item)
    if item.name then
      chosen = item
      Look()
    end
  end)

  local x = LIST + 28

  pick.back = UI.Box(pick, x, -40, WIDE - x - 18, ROWS * HIGH + 2)
  pick.icon = UI.Icon(pick.back, 10, -10, 26)
  pick.name = UI.Line(pick.back, "GameFontNormal", 44, -16, WIDE - x - 76)
  pick.text = UI.Label(pick.back, "GameFontHighlightSmall", 10, -44, WIDE - x - 38)
  pick.link = UI.Button(pick, "Put the link in", 18, -48 - ROWS * HIGH, LIST, function()
    if chosen then
      pick:Hide()
      Links.Put(Macros.Text(chosen))
    end
  end, "main", 24)
  pick.plain = UI.Button(pick, "Put its text in", x, -48 - ROWS * HIGH, 150, function()
    if chosen then
      pick:Hide()
      Links.Put(Macros.Plain(chosen))
    end
  end, "plain", 24)
  UI.Tip(pick.link, "Put the link in", "It goes into the line that you're writing, in Moo Chat or in the game's own chat. Whoever clicks on it sees the whole text first and adds it with one more click.")
  UI.Tip(pick.plain, "Put its text in", "The whole macro as words, in one line. That's for players without this addon: they have to make the macro themselves.")
  pick.anew = UI.Button(pick, "Make one", x + 158, -48 - ROWS * HIGH, WIDE - x - 176, function()
    pick:Hide()
    BN.OpenPage("maker")
  end, "quiet", 24)
  UI.Tip(pick.anew, "Macro Maker", "Puts a new one together out of your skills, without typing.")
  pick.note = UI.Label(pick, "GameFontHighlightSmall", 18, -78 - ROWS * HIGH, WIDE - 36)
  pick.note:SetTextColor(0.72, 0.67, 0.74)
  pick:SetScript("OnShow", Look)
end

-- opens the window with your macros, or closes it
function Macros.Pick()
  if not pick then
    Pick()
  elseif pick:IsShown() then
    pick:Hide()
    return
  end

  pick:Show()
  Look()
end

BN.On("UPDATE_MACROS", function()
  if pick and pick:IsShown() then
    BN.Safe(Look)
  end

  if card and card:IsShown() then
    BN.Safe(card.Look, card)
  end

  if shelf and shelf:IsShown() then
    BN.Safe(Arrange, true)
  end
end)

-- A click on such a link
function Macros.Open(sign, from, title)
  local waiting = true

  Links.Get(sign, from, function(code)
    local one = Macros.Read(code)

    waiting = false

    if one then
      Macros.Show(one, from ~= BN.name and from or "")
    else
      BN.Say("Nobody who has this macro is online right now. Try it again later.")
    end
  end)

  if waiting then
    BN.Say("Getting the macro%s...", title and " " .. title or "")
  end
end

-- a macro that's dropped on the line for writing
function Macros.Dropped()
  local kind, index = GetCursorInfo()

  if kind ~= "macro" then
    return false
  end

  for _, one in ipairs(Macros.List()) do
    if one.index == index then
      ClearCursor()
      Links.Put(Macros.Text(one))

      return true
    end
  end

  return false
end
