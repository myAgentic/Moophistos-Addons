-- Moophisto's herd: what all of his addons have in common. How many players use them, a tip for the creator, and where ideas and bugs go.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each of his addons. The first one that loads does the work for all of them, or the newest one if they differ.
--
-- The numbers: an addon can't reach the internet, so everybody with one of these addons is in a hidden chat channel. There each of them says now and
-- then which of the addons they have, and that's how many are there right now. For all players that there have ever been, nobody keeps a list. Every player
-- has a number of their own, made by chance, and from the most unlikely number that anybody has heard of comes a good guess of how many there are. The
-- addons pass that on to each other. Nobody can tell from it who you are.
--
-- Anybody can write into a chat channel, and what gets into these numbers stays there and is passed on. So nobody is believed much alone: a player counts
-- once, heights that nobody has in a world of this size don't count at all, and a long list of numbers only counts where two different players say the same.
--
-- What's saved with an addon's settings, for EbonForge to show: sketch2 = the numbers for all players so far (sketch without the 2 is from the first version),
-- live = { at, B, F, M, T }: how many had each addon the last time that somebody was listening here.

local VERSION = 4

local old = _G.MooHerd

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local byte, char, find, format, gsub, lower, match, sub = string.byte, string.char, string.find, string.format, string.gsub, string.lower, string.match, string.sub
local floor, log, max, min, random = math.floor, math.log, math.max, math.min, math.random

local MOO = "Moophisto"                 -- the character that gets the tips
local DISCORD = "ibryguy"               -- Moophisto's name on Discord
local MAILED = 10000                    -- the most gold that a mail can carry

local CHANNEL, TAG = "MooHerd", "MOO1"
local JOIN_AFTER, JOIN_LATEST = 25, 60  -- seconds after login. The game and the server bring their own channels first.
local CHANNELS = 10                     -- the game's limit
local BEAT, EACH = 600, 6               -- seconds until somebody says again that they're there: at least the first, and more the more there are
local GAP = 3                           -- seconds between two lines of yours
local SHARE = 60                        -- and between two of the long ones
local PAUSE = 300                       -- nobody has to say the long ones of an addon again before that
local NOTE = 60                         -- and between two notes of how many are there
local LETTERS = { "B", "F", "M", "T" }  -- Bull Necessities, Frostveil Finder, MooRanks, the Tradesman Panel
local PARTS = 256                       -- the guess is made from so many numbers
local HALF = 8388608
local TALL = 16                         -- one of 65,536 players has a higher number than that
local EVERYBODY = 50000                 -- more players than that have never been here
local BELIEVED = 60                     -- about so many one player alone can tell you
local FIRST = 500                       -- the first version was out for a day, so it can't know more
local BOTH = 600                        -- seconds in which two lists of different players belong together
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"      -- no s: a drunken character makes sh out of it

local herd = type(old) == "table" and old or { addons = {}, order = {} }

_G.MooHerd = herd
herd.version = VERSION

local addons, order = herd.addons, herd.order    -- letter -> { name, version, db }
local sketch = {}                       -- letter -> the numbers, 1 to PARTS
local roster = {}                       -- name -> { letters, at }
local told = {}                         -- letter -> name -> how many that one has counted, for your first minutes
local lines, troubles = {}, {}
local placed = {}                       -- name -> the number of that player. Whoever comes with another one later isn't counted again.
local views = {}                        -- letter -> name -> { list, at }: the long lists of others
local need = {}                         -- letter -> { left, at }: somebody new wants to hear that list from so many players, and when you say yours
local sent, quiet = {}, {}              -- letter -> your list as you've said it last, and when nobody needed that one any more
local inside, insideAt, startedAt, tryAt, lineAt, beatAt, shareAt, answerAt, answers = false, nil, nil, 0, -99, nil, -999, nil, 0
local calm, channels, noteAt = 0, nil, 0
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
    one.db.sketch2 = type(one.db.sketch2) == "table" and one.db.sketch2 or {}
    one.db.sketch2[letter] = Pack(sketch[letter])
  end
end

-- One more list, see at the top. Returns whether it lacks something that's known here, and how many different players have said theirs lately.
local function Merge(letter, list, sender)
  local have, said, now = sketch[letter] or Empty(), views[letter] or {}, GetTime()
  local alone, both, count, news, more = {}, {}, 0, false, false

  views[letter], said[sender] = said, { list = list, at = now }

  for name, one in pairs(said) do
    if now - one.at > BOTH then
      said[name] = nil
    else
      count = count + 1
    end
  end

  for index = 1, PARTS do
    local first, second = 0, 0

    for _, one in pairs(said) do
      local height = one.list[index] <= TALL and one.list[index] or 0

      if height > first then
        first, second = height, first
      elseif height > second then
        second = height
      end
    end

    alone[index], both[index] = max(have[index], first), max(have[index], second)
    more = more or have[index] > list[index]
  end

  -- a small number does no harm, so for that one player is enough
  if Guess(alone) <= BELIEVED then
    both = alone
  end

  for index = 1, PARTS do
    news = news or both[index] > have[index]
  end

  if news and Guess(both) <= EVERYBODY then
    sketch[letter] = both
    Keep(letter)
  end

  return more, count
end

local function Count(letter, place, height)
  sketch[letter] = sketch[letter] or Empty()

  if place >= 1 and place <= PARTS and height >= 1 and height <= TALL and sketch[letter][place] < height then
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

-- how many have this one right now, you included. It can also be one that you don't have.
local function Living(letter)
  local count, now, long = addons[letter] and 1 or 0, GetTime(), Beat() * 1.7

  for name, one in pairs(roster) do
    if now - one.at > long then
      roster[name] = nil
    elseif find(one.letters, letter, 1, true) then
      count = count + 1
    end
  end

  -- Others have been listening for longer. A big number only counts when two of them say it.
  if now - (insideAt or now) < Beat() * 1.3 then
    local first, second = 0, 0

    for _, number in pairs(told[letter] or {}) do
      first, second = max(first, number), max(second, min(first, number))
    end

    count = max(count, min(first, max(second, BELIEVED)))
  end

  return count
end

function herd:Live(letter)
  return inside and addons[letter] and Living(letter) or nil
end

-- writes down how many there are, for whoever looks into the saved files later
local function Note()
  local live = { at = time() }

  for _, letter in ipairs(LETTERS) do
    live[letter] = Living(letter)
  end

  for _, one in pairs(addons) do
    one.db.live = live
  end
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

  for _, letter in ipairs(LETTERS) do
    local count = 0

    for _, one in pairs(roster) do
      count = count + (find(one.letters, letter, 1, true) and 1 or 0)
    end

    list[#list + 1] = letter .. count + (addons[letter] and 1 or 0)
  end

  return "n;" .. table.concat(list, ",") .. ";?"
end

-- somebody said this list, you or another one
local function Said(letter)
  local one = need[letter]

  if one then
    one.left = one.left - 1

    if one.left < 1 then
      need[letter], quiet[letter] = nil, GetTime()
    end
  end
end

-- the numbers of one addon, when it's your turn
local function Share()
  local now = GetTime()

  if now - shareAt <= SHARE then
    return
  end

  for letter, one in pairs(need) do
    if now >= one.at and sketch[letter] then
      shareAt, sent[letter] = now, Pack(sketch[letter])
      need[letter], quiet[letter] = nil, now

      return Say(format("kk;%s;%s;?", letter, sent[letter]))
    end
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
  placed[sender] = placed[sender] or place .. "." .. height

  for index = 1, #letters do
    local letter = sub(letters, index, index)

    if placed[sender] == place .. "." .. height then
      Count(letter, tonumber(place), tonumber(height))
    end

    -- two of those who are here tell somebody new what they know about each addon
    if ask == "1" and sketch[letter] and not need[letter] then
      need[letter] = { left = 2, at = max(GetTime(), (quiet[letter] or -999) + PAUSE) + 5 + random() * 55 + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0) }
    end
  end

  -- somebody new wants to know. Two of all those who are here answer, whoever is first.
  if ask == "1" then
    answers = 0
  end

  if ask == "1" and not answerAt then
    local count = 0

    for _ in pairs(roster) do
      count = count + 1
    end

    -- those who have been listening for longer know more, so they go first
    answerAt = GetTime() + 2 + random() * min(40, 4 + count / 2) + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0)
  end
end

function heard.n(rest, sender)
  answers = answers + 1

  if answers > 1 then
    answerAt = nil
  end

  for letter, count in string.gmatch(rest, "([A-Z])(%d+)") do
    told[letter] = told[letter] or {}
    told[letter][sender] = min(5000, tonumber(count))
  end
end

-- the lines with one k are from the first version, which believed everything
function heard.kk(rest, sender)
  local letter, text = match(rest, "^([A-Z]);([^;]+);")
  local list = letter and Unpack(text)

  if list then
    local more, count = Merge(letter, list, sender)

    Said(letter)

    -- It didn't know everything, or nobody else has said the same yet: one more should, but not everybody at once. And nobody says the same thing twice for that.
    if (more or count < 2) and sketch[letter] and not need[letter] and sent[letter] ~= Pack(sketch[letter]) then
      need[letter] = { left = 1, at = GetTime() + 10 + random() * 60 }
    end
  end
end

-- Ebonhold's server puts "[Torment IV]" in front of everything that a player on a Torment says, in hidden channels, too. So a line begins where its tag is.
local function Line(text)
  local at = type(text) == "string" and find(text, TAG .. " ", 1, true)

  return at and at < 90 and sub(text, at) or ""
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  local word, rest = match(Line(text), "^" .. TAG .. " (%a+);(.*)$")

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
    end
  end

  -- the others have had a moment to answer
  if now - noteAt > NOTE and now - (insideAt or now) > 90 then
    noteAt = now
    Note()
  end

  Share()

  if lines[1] and now - lineAt >= GAP then
    lineAt = now
    SendChatMessage(TAG .. " " .. table.remove(lines, 1), "CHANNEL", nil, index)
  end
end

-- what an addon has saved about all players so far. The numbers of the first version only count when they can be right.
local function Read(db)
  for name, most in pairs({ sketch = FIRST, sketch2 = EVERYBODY }) do
    for known, text in pairs(type(db[name]) == "table" and db[name] or {}) do
      local list = Unpack(text)

      if list and type(known) == "string" and match(known, "^[A-Z]$") then
        for index = 1, PARTS do
          list[index] = list[index] <= TALL and list[index] or 0
        end

        if Guess(list) <= most then
          sketch[known] = sketch[known] or Empty()

          for index = 1, PARTS do
            sketch[known][index] = max(sketch[known][index], list[index])
          end
        end
      end
    end
  end

  db.sketch = nil
end

-- those that an older file of this kind has taken in before this one was there
for _, one in pairs(addons) do
  Read(one.db)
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
  Read(db)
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

-- One of the addons can know other languages: herd.Tongue(text) gives the words for it. Everything here is written in English.
local function Speak(text)
  return type(herd.Tongue) == "function" and herd.Tongue(text) or text
end

local function Label(parent, font, x, y, width, text)
  local label = parent:CreateFontString(nil, "OVERLAY", font)

  label:SetPoint("TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  label:SetText(Speak(text or ""))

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
  button:SetText(Speak(text))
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
  tip.state:SetText((bad and "|cffff7868" or "|cff60e070") .. Speak(text) .. "|r")
end

local function TipSum()
  return floor(tonumber(tip.gold:GetText()) or 0)
end

local function RefreshTip()
  local gold = TipSum()

  tip.send:SetText(Speak(gold > 0 and format("Send %s gold", Number(gold)) or "Type how much gold"))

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
    tip.gold = Box(tip, 90, -105, 90, "", 5)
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
  tip.state:SetText("|cffb5ada2" .. Speak(atMail and "" or Belt() and "It goes through your Toolbelt's mailbox." or "You need to be at a mailbox for this.") .. "|r")
  tip:Show()
  tip:Raise()
  RefreshTip()
  tip.gold:SetFocus()
end

-- What an addon wants to add to the text below, like how the last craft went. run returns a few words, or nil.
function herd:Note(letter, run)
  self.notes = self.notes or {}
  self.notes[letter] = run
end

-- a text to paste into Discord, with everything that helps to find a bug
function herd:Report()
  local list = {}

  for _, letter in ipairs(order) do
    list[#list + 1] = addons[letter].name .. " " .. addons[letter].version
  end

  local class = UnitClass("player")
  local text = format("%s | level %d %s | %s", table.concat(list, ", "), UnitLevel("player") or 0, class or "?", GetZoneText() or "?")

  for _, letter in ipairs(order) do
    local run = self.notes and self.notes[letter]
    local ok, words = pcall(run or type, "")

    if run and ok and type(words) == "string" and words ~= "" then
      text = format("%s | %s", text, sub(words, 1, 300))
    end
  end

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
    ideas.state:SetText("|cff60e070" .. Speak("Copied. Paste it with Ctrl+V.") .. "|r")
  else
    ideas.state:SetText("|cff60e070" .. Speak("Press Ctrl+C now, and paste it with Ctrl+V.") .. "|r")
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
    self.label:SetTextColor(1, 0.82, 0)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(Speak(title))
    GameTooltip:AddLine(Speak(words), 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  link:SetScript("OnLeave", function(self)
    self.label:SetTextColor(unpack(self.color))
    GameTooltip:Hide()
  end)

  function link:Write(words_)
    words_ = Speak(words_)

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
  footer.tip = Link(footer, "Tip the creator", { 0.72, 0.68, 0.64 }, function() herd:Tip() end, "Tip the creator", "Opens a mail to Moophisto. You only type how much gold.")
  footer.tip:SetPoint("RIGHT", footer.ideas, "LEFT", -16, 0)

  function footer:Refresh()
    self.count:Write(addons[letter] and herd:Words(letter) or "")
    self.tip:Write("Tip the creator")
    self.ideas:Write("Ideas or bugs?")
  end

  footers[#footers + 1] = footer
  footer:Refresh()

  return footer
end

-- Folds a window up to its title bar and opens it again, with a small button at its upper right corner or a double-click on the bar. That corner stays where it is.
-- Call it when only what stays has been drawn: the background, the title and the cross. wide, high: its size when it's folded. x, y: where the button is, from
-- that corner. after(folded): what else changes. window.folded says how it is, and nothing in it should show or hide itself meanwhile.
function herd:Fold(window, wide, high, x, y, after)
  local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
  local stay, gone, open = { [button] = true }, {}, nil

  for _, list in ipairs({ { window:GetChildren() }, { window:GetRegions() } }) do
    for _, one in ipairs(list) do
      stay[one] = true
    end
  end

  window.fold, window.folded = button, false
  button:SetWidth(20)
  button:SetHeight(18)
  button:SetPoint("TOPRIGHT", x, y)
  button:SetText("-")
  button:SetScript("OnClick", function() window:Fold(not window.folded) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(window.folded and "Open it again" or "Fold it up")
    GameTooltip:AddLine("A double-click on the bar does the same.", 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)

  -- where its middle is, or would be if it weren't folded up
  function window:Middle()
    local middleX, middleY = self:GetCenter()

    if middleX and self.folded then
      return self:GetRight() - open[1] / 2, self:GetTop() - open[2] / 2
    end

    return middleX, middleY
  end

  function window:Fold(on)
    on = on and true or false

    if self.folded == on then
      return
    end

    local right, top = self:GetRight(), self:GetTop()

    self.folded = on

    if on then
      open = { self:GetWidth(), self:GetHeight() }

      for _, list in ipairs({ { self:GetChildren() }, { self:GetRegions() } }) do
        for _, one in ipairs(list) do
          if not stay[one] and one:IsShown() then
            one:Hide()
            gone[#gone + 1] = one
          end
        end
      end
    end

    self:SetWidth(on and wide or open[1])
    self:SetHeight(on and high or open[2])

    if right and top then
      self:ClearAllPoints()
      self:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
    end

    if not on then
      for _, one in ipairs(gone) do
        one:Show()
      end

      gone = {}
    end

    button:SetText(on and "+" or "-")
    GameTooltip:Hide()

    if after then
      after(on)
    end
  end

  local clicked = -9

  window[window:GetScript("OnMouseUp") and "HookScript" or "SetScript"](window, "OnMouseUp", function(self, which)
    local _, my = GetCursorPosition()

    if which ~= "LeftButton" or not self:GetTop() or my / self:GetEffectiveScale() < self:GetTop() - high then
      return
    elseif GetTime() - clicked < 0.4 then
      clicked = -9
      self:Fold(not self.folded)
    else
      clicked = GetTime()
    end
  end)

  return button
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
