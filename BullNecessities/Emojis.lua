-- Emojis: little taurens in the place of :) ;) =P XD t(^_^t) and the like. Only the picture on your screen changes: what goes out is the text, so everybody else reads what you've typed, with this addon
-- as a small tauren, and without it as the old signs. The button with the face next to the line of Moo Chat has all of them, and a click writes the signs for one into the line. With a tick the game's own chat
-- shows them, too. With the mouse on one, in a line or in the list, it's shown large.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor = math.ceil, math.floor
local byte, find, format, gsub, lower, match, sub = string.byte, string.find, string.format, string.gsub, string.lower, string.match, string.sub

local ACROSS, DOWN = 8, 4               -- how many are on Emojis.blp next to and below each other
local SHEET_X, SHEET_Y, CELL = 512, 256, 64
local SIZE = 17                         -- in a line of the chat
local SEAT = 29                         -- in the list
local LARGE = 112                       -- with the mouse on it
local LINK = "bnface:"                  -- a picture that the mouse can find, with its place behind it

-- In the order of the picture: name, what stands for it, and what it says in the list. The first sign is the one that a click writes.
local FACES = {
  { "smile", ":) :-) =) =] :]" },
  { "grin", ":D :-D =D" },
  { "wink", ";) ;-) ;]" },
  { "tongue", ":P =P :-P ;P :p =p :-p ;p" },
  { "xd", "XD xD xd Xd" },
  { "sad", ":( :-( =( :[" },
  { "cry", ":'( ;( :,( T_T T.T ;_; QQ" },
  { "wow", ":O :-O =O :o =o :-o O_O o_O O_o o_o O.O O.o o.O" },
  { "angry", ">:( >:-( >=(" },
  { "hmm", ":/ :-/ =/ :\\ :-\\ =\\" },
  { "meh", ":| :-| =| -_- -.- -__-" },
  { "cool", "B-) 8-)" },
  { "heart", "<3" },
  { "broken", "</3" },
  { "happy", "^_^ ^^ ^.^ ^-^" },
  { "bird", "t(^_^t) t(^_^)t t(-_-t) t(-_-)t t(-.-t) t(^.^t)" },
  { "ouch", ">_< >.< >_> <_<" },
  { "kiss", ":* :-* =*" },
  { "salute", "o7 O7" },
  { "cute", ":3 =3 :-3" },
  { "sleep", "zzz Zzz zZz ZZZ zzzz" },
  { "horror", "D: D= D:<" },
  { "evil", ">:) >:-) >:D 3:)" },
  { "facepalm", ":facepalm:" },
  { "shrug", ":shrug:" },
  { "cheer", "\\o/ \\O/" },
  { "moo", ":moo:" },
  { "thumb", "(y) (Y) :+1:" },
  { "rich", "$_$ $.$" },
  { "cowpie", ":cowpie: :poop:" },
  { "rage", ":rage: >:O" },
  { "dead", "x_x X_X x.x X.X" },
}

local Emojis = { FACES = FACES }

BN.Emojis = Emojis

local signs = {}                        -- what somebody writes -> its place
local first = {}                        -- its place -> the sign that a click writes
local longest = 0
local START = "|TInterface\\AddOns\\BullNecessities\\Art\\Emojis:%d:%d:0:-3:%d:%d:%d:%d:%d:%d|t"

for place, face in ipairs(FACES) do
  for sign in string.gmatch(face[2], "%S+") do
    signs[sign] = place
    first[place] = first[place] or sign
    longest = math.max(longest, #sign)
  end

  signs[":" .. face[1] .. ":"] = place
end

local list                              -- the window with all of them
local linked                            -- how many pictures of this text are links already, or nil when it gets none

-- the picture as a part of a text
local function Picture(place, size)
  local column, row = (place - 1) % ACROSS, floor((place - 1) / ACROSS)
  local art = format(START, size, size, SHEET_X, SHEET_Y, column * CELL + 1, (column + 1) * CELL - 1, row * CELL + 1, (row + 1) * CELL - 1)

  if not linked then
    return art
  end

  -- the number keeps two of the same next to each other apart
  linked = linked + 1

  return format("|H%s%d:%d|h%s|h", LINK, place, linked, art)
end

-- more of the last letter only means more of it: ":)))", "xDDD", "zzzzz"
local function Once(word)
  if match(word, "^[zZ][zZ][zZ]+$") then
    return "zzz"
  end

  local last = sub(word, -1)

  while #word > 2 and find(last, "[%)%(DPp]") and sub(word, -2, -2) == last do
    word = sub(word, 1, -2)
  end

  return word
end

-- A word that's nothing but signs, like ":)", ":)))", "xDDD" or ":D:D". The pictures for it, or nil
local function Signs(word)
  word = Once(word)

  if signs[word] then
    return Picture(signs[word], SIZE)
  end

  local at, all, some = 1, "", 0

  while at <= #word do
    local place, long

    for size = math.min(longest, #word - at + 1), 2, -1 do
      place = signs[sub(word, at, at + size - 1)]

      if place then
        long = size
        break
      end
    end

    if not place then
      return nil
    end

    at, all, some = at + long, all .. Picture(place, SIZE), some + 1
  end

  return some > 0 and all or nil
end

-- One word of a line. last: nothing comes behind it
local function Word(word, last)
  -- most of them are only letters and numbers: "XD", "xDDD", "zzzz", "o7"
  if not find(word, "[^%w]") then
    local place = signs[word] or signs[Once(word)]

    return place and Picture(place, SIZE) or word
  end

  -- "D:" is a drive, a role or the start of a list, when something comes behind it
  if match(word, "^D[:=]$") and not last then
    return word
  end

  local done = Signs(word)

  if done then
    return done
  end

  -- with the end of a sentence behind it: ":)." or ":D!!"
  local core, rest = match(word, "^(.-)([%.,!%?]+)$")

  done = core and #core > 1 and Signs(core)

  if done then
    return done .. rest
  end

  -- right behind a word: "thanks:)"
  core, rest = match(word, "^(.*[%a!%?%.])([:;=]%-?[%)%(DP]+)$")
  done = core and not find(core, "[%(%[]") and Signs(rest)

  return done and core .. done or word
end

local function Plain(text, ends)
  -- the game doubles a "|" that somebody types
  local back = gsub(text, "||", "\001")

  back = gsub(back, "()(%S+)()", function(from, word, to)
    local meant = gsub(word, "\001", "|")
    local done = Word(meant, ends and not find(back, "%S", to))

    return done ~= meant and done or word
  end)

  return (gsub(back, "\001", "||"))
end

-- A text with little taurens. What belongs to a link, a picture or a color stays as it is. links: the mouse can find them, see Emojis.Point
function Emojis.Dress(text, links)
  local parts, at = {}, 1

  linked = links and 0 or nil

  while true do
    local from, _, kind = find(text, "|([HT])", at)
    -- "||H" is only a sign with an H behind it
    local real = from and not (from > 1 and byte(text, from - 1) == 124)
    local to = from and (kind == "H" and select(2, find(text, "|h.-|h", from)) or kind == "T" and select(2, find(text, "|t", from, true)))

    if not from then
      parts[#parts + 1] = Plain(sub(text, at), true)
      break
    elseif not real or not to then
      parts[#parts + 1] = Plain(sub(text, at, from + 1), false)
      at = from + 2
    else
      parts[#parts + 1] = Plain(sub(text, at, from - 1), false)
      parts[#parts + 1] = sub(text, from, to)
      at = to + 1
    end
  end

  return table.concat(parts)
end

-- The signs of such a link, or nil
function Emojis.Sign(link)
  return first[tonumber(match(link or "", "^" .. LINK .. "(%d+)"))]
end

-- And back into signs. The server doesn't know this kind of link, so it may never go out as one.
function Emojis.Plain(text)
  if type(text) == "string" and find(text, "|H" .. LINK, 1, true) then
    text = gsub(text, "|H(" .. LINK .. "%d+[^|]*)|h|T.-|t|h", function(link)
      local sign = Emojis.Sign(link)

      return sign and gsub(sign, "|", "||")
    end)
  end

  return text
end

-- One of them, large, with its signs below it

local glass

local function Glass()
  glass = CreateFrame("Frame", "BullNecessitiesEmoji", UIParent)
  glass:SetWidth(LARGE + 16)
  glass:SetHeight(LARGE + 32)
  glass:SetFrameStrata("TOOLTIP")
  glass:SetClampedToScreen(true)
  glass:Hide()
  UI.Fill(glass, 0.075, 0.057, 0.1, 0.97)
  UI.Edge(glass, 0.8)
  glass.face = glass:CreateTexture(nil, "ARTWORK")
  glass.face:SetTexture(BN.ART .. "EmojisLarge")
  glass.face:SetPoint("TOPLEFT", 8, -8)
  glass.face:SetWidth(LARGE)
  glass.face:SetHeight(LARGE)
  glass.words = UI.Line(glass, "GameFontHighlightSmall", 4, -LARGE - 13, LARGE + 8, "CENTER")
  glass.words:SetTextColor(0.75, 0.7, 0.77)
  -- The game doesn't always say that the mouse has left a link, see Pointing in PageChat.lua. Further away than a picture is wide, it's no longer on it.
  glass:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()

    if not self.owner:IsVisible() or not MouseIsOver(self.owner) or self.reach and math.max(math.abs(x - self.x), math.abs(y - self.y)) > self.reach then
      self:Hide()
    end
  end)
end

-- place: which one. owner: what the mouse is on. line: it's a picture in a line of it, or else the owner is the picture
local function Show(place, owner, line)
  if not glass then
    Glass()
  end

  local column, row = (place - 1) % ACROSS, floor((place - 1) / ACROSS)
  local words

  for sign in string.gmatch(FACES[place][2], "%S+") do
    if words and #words + #sign > 14 then
      break
    end

    words = words and words .. "  " .. sign or sign
  end

  glass.owner, glass.place = owner, place
  glass.x, glass.y = GetCursorPosition()
  glass.reach = line and SIZE * 1.3 * owner:GetEffectiveScale() or nil
  glass.face:SetTexCoord(column / ACROSS, (column + 1) / ACROSS, row / DOWN, (row + 1) / DOWN)
  glass.words:SetText(gsub(words, "|", "||"))
  glass:ClearAllPoints()

  if line then
    local scale = glass:GetEffectiveScale()

    glass:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", glass.x / scale, glass.y / scale + 14)
  else
    -- above the whole list, so that it's in nobody's way there
    glass:SetPoint("BOTTOM", list, "TOPLEFT", 5 + (column + 0.5) * SEAT, 4)
  end

  glass:Show()
end

function Emojis.Unpoint()
  if glass then
    glass:Hide()
  end
end

-- The mouse is on a link in a chat. Says whether it was one of these.
function Emojis.Point(talk, link)
  local place = tonumber(match(link or "", "^" .. LINK .. "(%d+)"))

  if not FACES[place or 0] then
    Emojis.Unpoint()

    return false
  end

  Show(place, talk, true)

  return true
end

-- The list with all of them, next to the line of a talk

local function Build()
  list = CreateFrame("Frame", "BullNecessitiesEmojis", UIParent)
  list:SetWidth(ACROSS * SEAT + 10)
  list:SetHeight(DOWN * SEAT + 28)
  list:SetFrameStrata("FULLSCREEN_DIALOG")
  list:SetClampedToScreen(true)
  list:EnableMouse(true)
  list:Hide()
  UI.Fill(list, 0.075, 0.057, 0.1, 0.99)
  UI.Edge(list, 0.8)
  tinsert(UISpecialFrames, "BullNecessitiesEmojis")
  list.seats = {}

  for place in ipairs(FACES) do
    local seat = CreateFrame("Button", nil, list)
    local column, row = (place - 1) % ACROSS, floor((place - 1) / ACROSS)
    local lit = seat:CreateTexture(nil, "HIGHLIGHT")

    seat:SetWidth(SEAT)
    seat:SetHeight(SEAT)
    seat:SetPoint("TOPLEFT", 5 + column * SEAT, -5 - row * SEAT)
    lit:SetTexture(1, 0.9, 0.7, 0.14)
    lit:SetAllPoints()
    seat.face = seat:CreateTexture(nil, "ARTWORK")
    seat.face:SetTexture(BN.ART .. "Emojis")
    seat.face:SetTexCoord(column / ACROSS, (column + 1) / ACROSS, row / DOWN, (row + 1) / DOWN)
    seat.face:SetPoint("TOPLEFT", 2, -2)
    seat.face:SetPoint("BOTTOMRIGHT", -2, 2)
    seat:SetScript("OnClick", function()
      local box = list.box

      if box then
        local text = box:GetText()

        box:SetFocus()
        -- a sign is a word of its own
        box:Insert((text ~= "" and not find(text, "%s$") and " " or "") .. first[place] .. " ")
      end

      -- with Shift several at once
      if not IsShiftKeyDown() then
        list:Hide()
      end
    end)
    seat:SetScript("OnEnter", function(self)
      list.words:SetText(gsub(FACES[place][2], "|", "||"))
      Show(place, self)
    end)
    seat:SetScript("OnLeave", function()
      list.words:SetText(list.about)
      Emojis.Unpoint()
    end)
    list.seats[place] = seat
  end

  list.words = UI.Line(list, "GameFontHighlightSmall", 9, -DOWN * SEAT - 11, ACROSS * SEAT - 8)
  list.words:SetTextColor(0.75, 0.7, 0.77)
  -- it closes by itself when nobody wants it any more
  list:SetScript("OnUpdate", function(self, elapsed)
    self.idle = (MouseIsOver(self) or self.owner and MouseIsOver(self.owner)) and 0 or (self.idle or 0) + elapsed

    if self.idle > 4 or not (self.owner and self.owner:IsVisible()) then
      self:Hide()
    end
  end)
end

-- opens it above a button, or closes it. box: the line that the signs go into
function Emojis.Pick(owner, box)
  if not list then
    Build()
  end

  if list:IsShown() and list.owner == owner then
    list:Hide()

    return
  end

  list.owner, list.box, list.idle = owner, box, 0
  list.about = BN.Tongue("Shift-click: several at once")
  list.words:SetText(list.about)
  list:SetScale(owner:GetEffectiveScale() / UIParent:GetEffectiveScale())
  list:ClearAllPoints()
  list:SetPoint("BOTTOMRIGHT", owner, "TOPRIGHT", 0, 3)
  list:Show()
end

function Emojis.List()
  return list
end

-- another look for what's written already: all lines are drawn again
function Emojis.Switch(option, on)
  BN.opt[option] = on
  BN.RefillChat()
end

-- the game's own chat, when you want it there as well
local SEEN = { "SAY", "YELL", "EMOTE", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "GUILD", "OFFICER", "WHISPER", "WHISPER_INFORM", "CHANNEL", "BN_WHISPER",
  "BN_WHISPER_INFORM" }

local function Game(_, _, text, ...)
  if BN.opt.emojis and BN.opt.emojisgame and type(text) == "string" and not BN.Chat.Filtering() then
    local dressed = Emojis.Dress(text, true)

    if dressed ~= text then
      return false, dressed, ...
    end
  end
end

-- large with the mouse on one in the game's chat, too. Another addon may have something of its own there, and that goes on.
local heard = {}

local function Hear()
  for _, name in ipairs(CHAT_FRAMES or {}) do
    local chat = _G[name]

    if type(chat) == "table" and chat.HookScript and not heard[chat] then
      heard[chat] = true

      for script, run in pairs({ OnHyperlinkEnter = function(self, link) BN.Safe(Emojis.Point, self, link) end, OnHyperlinkLeave = Emojis.Unpoint }) do
        if chat:GetScript(script) then
          chat:HookScript(script, run)
        else
          chat:SetScript(script, run)
        end
      end
    end
  end
end

BN.Start(function()
  Hear()

  -- the game makes more of them for whispers
  if type(FCF_OpenTemporaryWindow) == "function" then
    hooksecurefunc("FCF_OpenTemporaryWindow", Hear)
  end

  if type(ChatFrame_AddMessageEventFilter) == "function" then
    for _, kind in ipairs(SEEN) do
      ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. kind, Game)
    end
  end
end)
