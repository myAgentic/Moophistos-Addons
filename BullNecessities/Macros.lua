-- Macros for others. "[Macro: Charge #K7F3QM]" goes into the chat as plain words, and whoever has this addon sees a link, see Links.lua. A click on it brings the macro, and shows all of its text first. What
-- runs code is marked, and nobody ever gets a macro without a click. For players without this addon its text can go into the line instead.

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

local Macros = {}

BN.Macros = Macros

local pick, card                        -- the window with your macros, and the one with a macro of somebody else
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

  icon, name, body = Unpack(icon), strtrim((gsub(Unpack(name), "[%c|]", ""))), gsub(gsub(Unpack(body), "\r\n?", "\n"), "[%z\1-\9\11-\31]", "")

  if name == "" or #name > LETTERS * 3 or #body > LONG or strtrim(body) == "" then
    return nil
  end

  return { name = name, icon = match(icon, "^[Ii][Nn][Tt][Ee][Rr][Ff][Aa][Cc][Ee]\\[Ii][Cc][Oo][Nn][Ss]\\[%w_%-%.' ]+$") or BLANK, body = body }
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

local function Take(own)
  local one, from = card.one, card.from

  local function Go()
    local ok, words = Macros.Add(one, own)

    card.state:SetText((ok and UI.GREEN or UI.EMBER) .. BN.Tongue(words) .. "|r")
    card:Look()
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
  card.all = UI.Button(card, "", 18, 0, 198, function() Take(false) end, "main", 24)
  card.own = UI.Button(card, "", 224, 0, 198, function() Take(true) end, "plain", 24)
  card.maker = UI.Button(card, "Look at it in the Macro Maker", WIDE - 218, -57, 200, function()
    if BN.Maker.OpenText(card.one) then
      card:Hide()
    end
  end, "quiet", 20)
  UI.Tip(card.maker, "Look at it in the Macro Maker", "As lines with skills and their \"if\", and what it does in plain words. There you can change it before you take it.")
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

  UI.Show(card.maker, BN.Switch.On("maker") and BN.Maker.Read(one.body, one.name) ~= nil)
  card.title:SetText(from ~= "" and BN.Speak("A macro from %s", from) or "A macro")
  card.icon:SetTexture(one.icon)
  BN.Verbatim(card.name, one.name)
  card.about:SetText(BN.Speak("%d of 255 letters", #one.body))
  BN.Verbatim(card.text, Painted(one))
  card.state:SetText(hides > 0 and RED .. BN.Tongue("The red lines run code. Only add it when you trust who it's from.") .. "|r" or "Read it first. Nothing is added without your click.")
  card:Show()
  card:Look()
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
