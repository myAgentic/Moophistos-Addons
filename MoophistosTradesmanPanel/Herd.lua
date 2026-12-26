-- Moophisto's herd: what all of his addons have in common. How many players use them, a tip for the creator, and where ideas and bugs go.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each of his addons. The first one that loads does the work for all of them, or the newest one if they differ.
--
-- The numbers: an addon can't reach the internet, so everybody with one of these addons is in a hidden chat channel. There each of them says now and
-- then which of the addons they have, and that's how many are there right now. For all players that there have ever been, nobody keeps a list. Every player
-- has a number of their own, made by chance, and from the most unlikely number that anybody has heard of comes a good guess of how many there are. The
-- addons pass that on to each other. Nobody can tell from it who you are.

local VERSION = 1

local old = _G.MooHerd

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local byte, char, find, format, gsub, lower, match, sub = string.byte, string.char, string.find, string.format, string.gsub, string.lower, string.match, string.sub
local floor, log, max, min, random = math.floor, math.log, math.max, math.min, math.random

local MOO = "Moophistos"                -- the character that gets the tips
local DISCORD = "ibryguy"               -- Moophisto's name on Discord
local MAILED = 10000                    -- the most gold that a mail can carry

local CHANNEL, TAG = "MooHerd", "MOO1"
local JOIN_AFTER, JOIN_LATEST = 25, 60  -- seconds after login. The game and the server bring their own channels first.
local CHANNELS = 10                     -- the game's limit
local BEAT, EACH = 600, 6               -- seconds until somebody says again that they're there: at least the first, and more the more there are
local GAP = 3                           -- seconds between two lines of yours
local SHARE = 120                       -- and between two of the long ones
local PARTS = 256                       -- the guess is made from so many numbers
local HALF = 8388608
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"      -- no s: a drunken character makes sh out of it

local herd = type(old) == "table" and old or { addons = {}, order = {} }

_G.MooHerd = herd
herd.version = VERSION

local addons, order = herd.addons, herd.order    -- letter -> { name, version, db }
local sketch = {}                       -- letter -> the numbers, 1 to PARTS
local roster = {}                       -- name -> { letters, at }
local told = {}                         -- letter -> how many somebody else has counted, for the first minutes
local lines, troubles = {}, {}
local inside, insideAt, startedAt, tryAt, lineAt, beatAt, shareAt, answerAt = false, nil, nil, 0, -99, nil, -999, nil
local shareTurn, calm, channels = 0, 0, nil
local mine                              -- { place, height }: your own number
local footers = {}

local function Safe(run, ...)
  local ok, problem = pcall(run, ...)

  if not ok then
    geterrorhandler()(problem)
  end

  return ok
end

-- The guess. Each player is a number between 1 and PARTS, and a height: 1 for half of them, 2 for a quarter, 3 for an eighth, and so on. For each number only the
-- highest height counts. This way of counting is known as HyperLogLog.

local function Hash(text)
  local value = 7

  for index = 1, #text do
    value = (value * 131 + byte(text, index)) % 2147483629
  end

  value = value + 1

  for _ = 1, 4 do
    value = value * 48271 % 2147483647
  end

  return value
end

local function Height(value)
  local height = 1

  while value % 2 == 0 and height < 30 do
    value, height = value / 2, height + 1
  end

  return height
end

local function Empty()
  local list = {}

  for index = 1, PARTS do
    list[index] = 0
  end

  return list
end

-- five bits for each number, six in each letter
local function Pack(list)
  local out, value, bits = {}, 0, 0

  for index = 1, PARTS do
    value, bits = value * 32 + min(31, list[index]), bits + 5

    while bits >= 6 do
      local top = 2 ^ (bits - 6)
      local letter = floor(value / top)

      out[#out + 1] = sub(ABC, letter + 1, letter + 1)
      value, bits = value - letter * top, bits - 6
    end
  end

  if bits > 0 then
    local letter = value * 2 ^ (6 - bits)

    out[#out + 1] = sub(ABC, letter + 1, letter + 1)
  end

  return table.concat(out)
end

local WHERE

local function Unpack(text)
  local list, value, bits = {}, 0, 0

  if not WHERE then
    WHERE = {}

    for index = 1, #ABC do
      WHERE[byte(ABC, index)] = index - 1
    end
  end

  if type(text) ~= "string" or #text ~= math.ceil(PARTS * 5 / 6) then
    return nil
  end

  for index = 1, #text do
    local letter = WHERE[byte(text, index)]

    if not letter then
      return nil
    end

    value, bits = value * 64 + letter, bits + 6

    while bits >= 5 and #list < PARTS do
      local top = 2 ^ (bits - 5)
      local number = floor(value / top)

      list[#list + 1], value, bits = number, value - number * top, bits - 5
    end
  end

  return #list == PARTS and list or nil
end

local function Guess(list)
  local sum, none = 0, 0

  for index = 1, PARTS do
    sum, none = sum + 2 ^ -list[index], none + (list[index] == 0 and 1 or 0)
  end

  local guess = 0.7213 / (1 + 1.079 / PARTS) * PARTS * PARTS / sum

  -- for few players it's better to go by the numbers that nobody has
  if guess <= 2.5 * PARTS and none > 0 then
    guess = PARTS * log(PARTS / none)
  end

  return max(1, floor(guess + 0.5))
end

local function Keep(letter)
  for _, one in pairs(addons) do
    one.db.sketch = type(one.db.sketch) == "table" and one.db.sketch or {}
    one.db.sketch[letter] = Pack(sketch[letter])
  end
end

-- takes over what's higher. Returns whether it has, and whether the other one lacks something that's known here.
local function Merge(letter, list)
  local have, news, more = sketch[letter] or Empty(), false, false
  local both = {}

  for index = 1, PARTS do
    both[index] = max(have[index], list[index])
    news, more = news or list[index] > have[index], more or have[index] > list[index]
  end

  -- nobody finds that many new players at once
  if news and Guess(both) > Guess(have) * 4 + 400 then
    return false, more
  elseif news then
    sketch[letter] = both
    Keep(letter)
  end

  return news, more
end

local function Count(letter, place, height)
  sketch[letter] = sketch[letter] or Empty()

  if place >= 1 and place <= PARTS and height >= 1 and height <= 30 and sketch[letter][place] < height then
    sketch[letter][place] = height
    Keep(letter)
  end
end

-- Who is there

local function Beat()
  local count = 1

  for _ in pairs(roster) do
    count = count + 1
  end

  return max(BEAT, count * EACH)
end

function herd:Live(letter)
  if not inside or not addons[letter] then
    return nil
  end

  local count, now, long = 1, GetTime(), Beat() * 1.7

  for name, one in pairs(roster) do
    if now - one.at > long then
      roster[name] = nil
    elseif find(one.letters, letter, 1, true) then
      count = count + 1
    end
  end

  -- others have been listening for longer
  if now - (insideAt or now) < Beat() * 1.3 then
    count = max(count, told[letter] or 0)
  end

  return count
end

function herd:Total(letter)
  return sketch[letter] and max(Guess(sketch[letter]), self:Live(letter) or 1) or nil
end

local function Number(number)
  local text = tostring(number)

  while true do
    local more, changes = gsub(text, "^(%d+)(%d%d%d)", "%1,%2")

    if changes == 0 then
      return text
    end

    text = more
  end
end

function herd:Words(letter)
  local live, total = self:Live(letter), self:Total(letter)
  local db = addons[letter] and addons[letter].db

  if db and db.alone then
    return "You aren't counted"
  end

  return format("%s%s", live and format("|cff60e070%s online|r, ", Number(live)) or "", total and format("%s%s player%s so far", total > 20 and "about " or "", Number(total), total == 1 and "" or "s") or "")
end

-- The channel

local function Ours(channel, name)
  return lower(name or "") == lower(CHANNEL) or gsub(lower(channel or ""), "^%d+%.%s*", "") == lower(CHANNEL)
end

local function Letters()
  local list = {}

  for _, letter in ipairs(order) do
    list[#list + 1] = letter .. addons[letter].version
  end

  return table.concat(list, ",")
end

local function Say(line)
  lines[#lines + 1] = line
end

-- I'm here. ask: tell me what you know, too.
local function Hello(ask)
  beatAt = GetTime() + Beat() * (0.85 + 0.3 * random())
  Say(format("hi;%s;%d.%d;%d;?", Letters(), mine.place, mine.height, ask and 1 or 0))
end

local function Numbers()
  local list = {}

  for _, letter in ipairs({ "B", "F", "M", "T" }) do
    local count = 0

    for _, one in pairs(roster) do
      count = count + (find(one.letters, letter, 1, true) and 1 or 0)
    end

    list[#list + 1] = letter .. count + (addons[letter] and 1 or 0)
  end

  return "n;" .. table.concat(list, ",") .. ";?"
end

-- the numbers of one addon, the next one each time
local function Share()
  local letters = {}

  for letter in pairs(sketch) do
    letters[#letters + 1] = letter
  end

  table.sort(letters)

  if letters[1] and GetTime() - shareAt > SHARE then
    shareAt, shareTurn = GetTime(), shareTurn % #letters + 1
    Say(format("k;%s;%s;?", letters[shareTurn], Pack(sketch[letters[shareTurn]])))
  end
end

local heard = {}

function heard.hi(rest, sender)
  local letters, place, height, ask = match(rest, "^([%w%.,]*);(%d+)%.(%d+);(%d);")

  if not letters then
    return
  end

  letters = gsub(letters, "[^A-Z]", "")
  roster[sender] = { letters = letters, at = GetTime() }

  for index = 1, #letters do
    Count(sub(letters, index, index), tonumber(place), tonumber(height))
  end

  -- somebody new wants to know. One of all those who are here answers, whoever is first.
  if ask == "1" and not answerAt then
    local count = 0

    for _ in pairs(roster) do
      count = count + 1
    end

    -- those who have been listening for longer know more, so they go first
    answerAt = GetTime() + 2 + random() * min(40, 4 + count / 2) + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0)
  end
end

function heard.n(rest)
  answerAt = nil

  for letter, count in string.gmatch(rest, "([A-Z])(%d+)") do
    told[letter] = min(5000, tonumber(count))
  end
end

function heard.k(rest)
  local letter, text = match(rest, "^([A-Z]);([^;]+);")
  local list = letter and Unpack(text)

  if list then
    local _, more = Merge(letter, list)

    -- it didn't know everything: somebody should say so, but not everybody at once
    if more and (not shareAt or GetTime() - shareAt > SHARE) and not herd.again then
      herd.again = { at = GetTime() + 10 + random() * 60, letter = letter }
    elseif not more and herd.again and herd.again.letter == letter then
      herd.again = nil
    end
  end
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  local word, rest = match(type(text) == "string" and text or "", "^" .. TAG .. " (%a+);(.*)$")

  if word and heard[word] and Ours(channel, name) and sender and sender ~= "" and sender ~= UnitName("player") then
    Safe(heard[word], rest, sender)
  end
end

local function Channels()
  local list, count = { GetChannelList() }, 0

  for index, value in ipairs(list) do
    count = count + (type(value) == "string" and 1 or 0)
    list[index] = tostring(value)
  end

  return table.concat(list, ","), count
end

-- does nobody of the addons want to be counted?
local function Alone()
  for _, one in pairs(addons) do
    if one.db.alone then
      return true
    end
  end

  return false
end

local function Work()
  local now = GetTime()
  local index = GetChannelName(CHANNEL)
  local there = type(index) == "number" and index > 0

  if there ~= inside then
    inside, insideAt = there, there and now or nil

    if there and not Alone() then
      Hello(true)
    end
  end

  if Alone() then
    if there and now >= tryAt then
      tryAt = now + 15
      LeaveChannelByName(CHANNEL)
    end

    return
  elseif not there then
    local list, count = Channels()

    calm, channels = list == channels and calm + 1 or 0, list

    if now - startedAt >= JOIN_AFTER and (calm >= 5 or now - startedAt > JOIN_LATEST) and now >= tryAt and count < CHANNELS then
      tryAt = now + 120
      JoinChannelByName(CHANNEL, nil, DEFAULT_CHAT_FRAME:GetID())
    end

    return
  elseif UnitIsAFK("player") then
    return                              -- a line would end it
  end

  if beatAt and now >= beatAt then
    Hello()
  end

  if answerAt and now >= answerAt then
    answerAt = nil

    if now - insideAt > 60 then
      Say(Numbers())
      Share()
    end
  end

  if herd.again and now >= herd.again.at then
    shareTurn = 0

    local letter = herd.again.letter

    herd.again = nil

    if sketch[letter] and now - shareAt > SHARE then
      shareAt = now
      Say(format("k;%s;%s;?", letter, Pack(sketch[letter])))
    end
  end

  if lines[1] and now - lineAt >= GAP then
    lineAt = now
    SendChatMessage(TAG .. " " .. table.remove(lines, 1), "CHANNEL", nil, index)
  end
end

-- One of the addons is there. letter: each addon has one of its own. db: a table in what it saves
function herd:Join(letter, name, version, db)
  if addons[letter] then
    return
  end

  addons[letter] = { name = name, version = gsub(version or "1.0", "[^%d%.]", ""), db = db }
  order[#order + 1] = letter
  table.sort(order)

  -- one number for all of them, the one that's been there first
  local id

  for _, one in pairs(addons) do
    id = type(one.db.id) == "string" and (not id or one.db.id < id) and one.db.id or id
  end

  id = id or format("%s.%d.%d", UnitGUID("player") or UnitName("player") or "?", time(), random(1, 1000000))

  for _, one in pairs(addons) do
    one.db.id = id
  end

  -- the place comes from the upper part of the number and the height from the lower one, so that they have nothing to do with each other
  local value = Hash(id)

  mine = { place = floor(value / HALF) % PARTS + 1, height = Height(value % HALF) }

  for known, text in pairs(type(db.sketch) == "table" and db.sketch or {}) do
    local list = Unpack(text)

    if list and type(known) == "string" and match(known, "^[A-Z]$") then
      sketch[known] = sketch[known] or Empty()

      for index = 1, PARTS do
        sketch[known][index] = max(sketch[known][index], list[index])
      end
    end
  end

  Count(letter, mine.place, mine.height)
  Keep(letter)

  if inside then
    Hello()                             -- one more of them than a moment ago
  end
end

-- what went wrong, for the text that goes with a bug
function herd:Trouble(letter, text)
  if type(text) == "string" and (not troubles[1] or troubles[1].text ~= text) then
    table.insert(troubles, 1, { letter = letter, text = text, at = time() })
    troubles[4] = nil
  end
end

-- The two small windows

local function Edge(frame, alpha)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetTexture(0.91, 0.6, 0.27, alpha)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
  end
end

local function Label(parent, font, x, y, width, text)
  local label = parent:CreateFontString(nil, "OVERLAY", font)

  label:SetPoint("TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  label:SetText(text or "")

  return label
end

local function Window(name, width, height, title)
  local window = CreateFrame("Frame", name, UIParent)

  window:SetWidth(width)
  window:SetHeight(height)
  window:SetPoint("CENTER", 0, 60)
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

  local back = window:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 1)
  back:SetAllPoints()
  Edge(window, 0.95)
  Label(window, "GameFontNormalLarge", 18, -15, width - 60, title)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", 0, 0)
  close:SetScript("OnClick", function() window:Hide() end)

  return window
end

local function Button(parent, text, x, y, width, run)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(text)
  button:SetScript("OnClick", run)

  return button
end

local boxes = 0

local function Box(parent, x, y, width, text, letters)
  boxes = boxes + 1

  local box = CreateFrame("EditBox", "MooHerdBox" .. boxes, parent, "InputBoxTemplate")

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetText(text)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)

  return box
end

local tip, ideas
local atMail, sending = false, nil      -- sending: { to, copper, before, at, asked }

local function Belt()
  local service = type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.ToolbeltService

  if type(service) ~= "table" or type(service.GetState) ~= "function" then
    return nil
  end

  local ok, state = pcall(service.GetState)

  return ok and type(state) == "table" and type(state.owned) == "table" and state.owned.mail and type(service.OpenMailbox) == "function" and service or nil
end

local function TipState(text, bad)
  tip.state:SetText((bad and "|cffff7868" or "|cff60e070") .. text .. "|r")
end

local function TipSum()
  return floor(tonumber(tip.gold:GetText()) or 0)
end

local function RefreshTip()
  local gold = TipSum()

  tip.send:SetText(gold > 0 and format("Send %s gold", Number(gold)) or "Send")

  if sending or gold < 1 then
    tip.send:Disable()
  else
    tip.send:Enable()
  end
end

-- nothing else may go out with it, like something that's still in the mail window
local function OnlyGold()
  if ClearSendMail then
    ClearSendMail()
  end

  if SetSendMailCOD then
    SetSendMailCOD(0)
  end

  for index = 1, 12 do
    if GetSendMailItem and GetSendMailItem(index) then
      return false
    end
  end

  return true
end

local function SendTip()
  local job = sending

  if not OnlyGold() then
    sending = nil
    TipState("There's still something in your mail window. Take it out first.", true)

    return RefreshTip()
  end

  job.asked = nil
  job.at, job.before = GetTime(), GetMoney()
  SetSendMailMoney(job.copper)
  SendMail(job.to, "A tip for Moophisto", job.words)
end

local function Send()
  local gold, to = TipSum(), strtrim(tip.to:GetText() or "")

  if sending or gold < 1 then
    return
  elseif to == "" then
    return TipState("Who should get it?", true)
  elseif gold > MAILED then
    return TipState(format("One mail can carry %s gold at the most.", Number(MAILED)), true)
  elseif GetMoney() < gold * 10000 + 30 then
    return TipState("You don't have that much on you.", true)
  end

  local words = strtrim(tip.words:GetText() or "")

  sending = { to = to, copper = gold * 10000, words = words ~= "" and words or "Moo!", at = GetTime() }

  if atMail then
    SendTip()
  elseif Belt() then
    sending.asked = true
    TipState("Opening your Toolbelt's mailbox...")
    pcall(Belt().OpenMailbox)
  else
    sending = nil
    TipState("Go to any mailbox. This window stays open, and then the button works.", true)
  end

  RefreshTip()
end

local function Sent(ok, why)
  local job = sending

  sending = nil

  if ok then
    PlaySound("LOOTWINDOWCOINSOUND")
    TipState(format("%s gold for %s. Thank you! Moo!", Number(job.copper / 10000), job.to))
  else
    TipState(why or "The mail didn't go out, and your gold is still here.", true)
  end

  RefreshTip()
end

-- a mail window with everything filled in but the gold
function herd:Tip()
  if not tip then
    tip = Window("MooHerdTip", 372, 236, "Tip the creator")
    Label(tip, "GameFontHighlightSmall", 18, -42, 336, "Do you like these addons? Moophisto takes tips in gold, by mail. It's a present: everything works the same without it.")
    Label(tip, "GameFontNormalSmall", 18, -84, 60, "To")
    tip.to = Box(tip, 90, -79, 170, MOO, 12)
    Label(tip, "GameFontNormalSmall", 18, -110, 60, "Gold")
    tip.gold = Box(tip, 90, -105, 90, "1000", 5)
    tip.gold:SetNumeric(true)
    tip.gold:SetScript("OnTextChanged", RefreshTip)
    Label(tip, "GameFontNormalSmall", 18, -136, 60, "Words")
    tip.words = Box(tip, 90, -131, 258, "Thank you!", 200)
    tip.state = Label(tip, "GameFontHighlightSmall", 18, -160, 336)
    tip.send = Button(tip, "Send", 18, -196, 160, Send)
    Button(tip, "Ideas or bugs?", 184, -196, 170, function()
      tip:Hide()
      herd:Ideas()
    end)
    tip:SetScript("OnHide", function() sending = nil end)
  end

  tip.to:SetText(MOO)
  tip.state:SetText("|cffb5ada2" .. (atMail and "" or Belt() and "It goes through your Toolbelt's mailbox." or "You need to be at a mailbox for this.") .. "|r")
  tip:Show()
  tip:Raise()
  RefreshTip()
  tip.gold:SetFocus()
end

-- a text to paste into Discord, with everything that helps to find a bug
function herd:Report()
  local list = {}

  for _, letter in ipairs(order) do
    list[#list + 1] = addons[letter].name .. " " .. addons[letter].version
  end

  local class = UnitClass("player")
  local text = format("%s | level %d %s | %s", table.concat(list, ", "), UnitLevel("player") or 0, class or "?", GetZoneText() or "?")

  for _, one in ipairs(troubles) do
    text = format("%s | error: %s", text, sub(gsub(one.text, "%s+", " "), 1, 200))
  end

  return text
end

local function Copy(box, text)
  box:SetText(text)
  box:SetFocus()
  box:HighlightText()

  if type(_G.CopyToClipboard) == "function" and pcall(_G.CopyToClipboard, text) then
    ideas.state:SetText("|cff60e070Copied. Paste it with Ctrl+V.|r")
  else
    ideas.state:SetText("|cff60e070Press Ctrl+C now, and paste it with Ctrl+V.|r")
  end
end

function herd:Ideas()
  if not ideas then
    ideas = Window("MooHerdIdeas", 400, 226, "Ideas or bugs?")
    Label(ideas, "GameFontHighlight", 18, -44, 364, "Message Moophisto on Discord. His name there is:")
    ideas.name = Box(ideas, 24, -64, 240, DISCORD, 40)
    Button(ideas, "Copy", 276, -63, 106, function() Copy(ideas.name, DISCORD) end)
    Label(ideas, "GameFontHighlightSmall", 18, -100, 364, "Is something broken? Send this with it, then he knows your versions and what went wrong:")
    ideas.text = Box(ideas, 24, -130, 240, "", 2000)
    Button(ideas, "Copy", 276, -129, 106, function() Copy(ideas.text, herd:Report()) end)
    ideas.state = Label(ideas, "GameFontHighlightSmall", 18, -160, 364)
    Button(ideas, "Tip the creator", 18, -188, 160, function()
      ideas:Hide()
      herd:Tip()
    end)
  end

  ideas.name:SetText(DISCORD)
  ideas.text:SetText(self:Report())
  ideas.text:SetCursorPosition(0)
  ideas.state:SetText("")
  ideas:Show()
  ideas:Raise()
end

-- A line for the bottom of a window: how many use this addon, and the ways to the two windows

local function Link(parent, text, color, run, title, words)
  local link = CreateFrame("Button", nil, parent)

  link:SetHeight(14)
  link.label = link:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  link.label:SetPoint("LEFT")
  link.color = color
  link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  link:SetScript("OnClick", run)
  link:SetScript("OnEnter", function(self)
    self.label:SetTextColor(1, 1, 1)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(words, 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  link:SetScript("OnLeave", function(self)
    self.label:SetTextColor(unpack(self.color))
    GameTooltip:Hide()
  end)

  function link:Write(words_)
    if self.words ~= words_ then
      self.words = words_
      self.label:SetText(words_)
      self:SetWidth(max(1, self.label:GetStringWidth()))
    end
  end

  link.label:SetTextColor(unpack(color))
  link:Write(text)

  return link
end

function herd:Footer(parent, letter)
  local footer = CreateFrame("Frame", nil, parent)

  footer:SetHeight(14)
  footer.count = Link(footer, "", { 0.72, 0.68, 0.64 }, function(_, which)
    if which == "RightButton" then
      local off = not addons[letter].db.alone

      for _, one in pairs(addons) do
        one.db.alone = off or nil
      end

      footer:Refresh()
    end
  end, "Moophisto's herd", "How many players use this addon right now, and a good guess of how many different ones there have been. They're counted through a hidden chat "
    .. "channel.\n\nRight-click: don't count me, or count me again.")
  footer.count:SetPoint("LEFT")
  footer.ideas = Link(footer, "Ideas or bugs?", { 0.72, 0.68, 0.64 }, function() herd:Ideas() end, "Ideas or bugs?", "Message Moophisto on Discord: " .. DISCORD)
  footer.ideas:SetPoint("RIGHT")
  footer.tip = Link(footer, "Tip the creator", { 1, 0.82, 0 }, function() herd:Tip() end, "Tip the creator", "Opens a mail to Moophisto. You only type how much gold.")
  footer.tip:SetPoint("RIGHT", footer.ideas, "LEFT", -16, 0)

  function footer:Refresh()
    self.count:Write(addons[letter] and herd:Words(letter) or "")
  end

  footers[#footers + 1] = footer
  footer:Refresh()

  return footer
end

-- Events

local frame = herd.frame or CreateFrame("Frame")
local clock, slow = 0, 0

herd.frame = frame

for _, event in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_LEAVE", "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "UI_ERROR_MESSAGE" }) do
  frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
  local text, sender, _, channel, _, _, _, _, name = ...

  if event == "PLAYER_LOGIN" then
    startedAt = GetTime()

    for _, one in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }) do
      ChatFrame_AddMessageEventFilter(one, function(_, _, _, _, _, where, _, _, _, _, whose) return Ours(where, whose) end)
    end
  elseif event == "CHAT_MSG_CHANNEL" then
    Hear(...)
  elseif event == "CHAT_MSG_CHANNEL_LEAVE" then
    if sender and Ours(channel, name) then
      roster[sender] = nil
    end
  elseif event == "MAIL_SHOW" then
    atMail = true

    if sending and sending.asked then
      sending.asked, sending.go = nil, GetTime() + 0.6
    elseif tip and tip:IsShown() and not sending then
      tip.state:SetText("")
    end
  elseif event == "MAIL_CLOSED" then
    atMail = false
  elseif sending and sending.before then
    if event == "MAIL_SEND_SUCCESS" then
      Sent(true)
    elseif event == "MAIL_FAILED" then
      Sent(false, sending.why)
    elseif event == "UI_ERROR_MESSAGE" then
      sending.why = text
    end
  end
end)

frame:SetScript("OnUpdate", function(_, elapsed)
  clock, slow = clock + elapsed, slow + elapsed

  if clock < 0.5 or not startedAt then
    return
  end

  clock = 0

  if sending and sending.go and GetTime() >= sending.go then
    sending.go = nil
    Safe(SendTip)
  elseif sending and GetTime() - sending.at > 10 then
    Sent(false, sending.before and GetMoney() <= sending.before - sending.copper and "It's on its way, but the server hasn't said so." or sending.why or (sending.before and "The server hasn't answered."
      or "The mailbox didn't open."))
  end

  if slow >= 1 then
    slow = 0

    if next(addons) then
      Safe(Work)
    end

    for _, footer in ipairs(footers) do
      if footer:IsVisible() then
        footer:Refresh()
      end
    end
  end
end)
