-- Moo Chat on the screen: at the top a tab for everything that isn't about a single player, at the left the players who you talk to, at the right what was said, and below it the line to
-- write in. The page in the big window and the small window of its own show the same. What was said is in Chat.lua, and ChatGame.lua has what it takes over from the game's own chat.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Chat, Skin = BN.UI, BN.Chat, MooSkin
local abs, floor, max, min = math.abs, math.floor, math.max, math.min
local date, find, format, gsub, lower, match, sub, upper = date, string.find, string.format, string.gsub, string.lower, string.match, string.sub, string.upper

local SIDE, ROW, LOWROW = 142, 34, 20     -- how wide the list of names is at first in the big window, how high one of its lines, and one that only has the name
local NARROW = 58                       -- and how wide in the small window, like in Moophisto's own (his picture, December 31, 2026: "this is moochat perfect ratios, make this default")
local GAP, STRIP = 7, 13                -- the line between the names and the talk that one can pull at, and what's left of the names when they're folded away
local LEASTNAMES, LEASTTALK = 54, 150   -- neither of them gets narrower than that
local AIR, LESS = 15, 9                 -- the room around the word on a tab, and what's left of it when they'd need a second line
local COUNT = 52                        -- how much room the number of letters takes at the end of the line
local NEARLY, FULL = 200, 2500          -- from here on that number is golden, and so many letters fit into the line
local PLAIN, WARM = { 0.62, 0.57, 0.65 }, { 1, 0.82, 0.45 }
local TAB = 19                          -- how high a tab is
local TABS = 8                          -- so many talks that you've had open are remembered
local LONGEST = 12                      -- letters of a character's name
local OLDER = 60                        -- so many lines of the past are shown at first
-- our own links: an address, a player, a tab, the lines before the first one, and the time in front of a line, which copies it
local WEB, NAME, KEY, OLD, COPY = "bnweb:", "bnname:", "bnkey:", "bnold:", "bncopy:"

local current                           -- the talk that's open, in both places
local aim                               -- who gets what you write while that's one that is only for reading
local RED = "|cffff6052"                -- for the Torment that somebody is on
-- a few kinds of lines have a color of their own, like in the game
local YELL, EMOTE = { 1, 0.35, 0.3 }, { 1, 0.6, 0.36 }
local views = {}
local window, waits                     -- the small window, and who has written during a fight
local later = {}                        -- key -> how many lines of the past are shown
local drafts = {}                       -- key -> what you've begun to write there
local touched = 0                       -- when you've last done something in the talk that's open, or something was said there
local PEEKS, MANY, PEEK = 3, 6, 14      -- so many of the last lines of Main stand above a talk, in a high window more, and how high each of them is
local LOFTY = 380                       -- from this height on a window is a high one
local LIT = 10                          -- seconds in which something new gets brighter and darker. After that it only stays bright.
local closedAt = -9999                  -- when you've closed the small window
local QUIET = 600                       -- seconds after that in which the next whisper only brings its bar
-- two of the game's colors for classes can't be read on this ground
local BRIGHT = { SHAMAN = "|cff4da3ff", DEATHKNIGHT = "|cffff5a6e" }

-- somebody whose class nobody knows yet: a color that no class has, and not gold, which is for what comes next
local UNKNOWN = "|cffa9c1e0"

local function Hex(class)
  local color = RAID_CLASS_COLORS[class or ""]

  return BRIGHT[class or ""] or color and format("|cff%02x%02x%02x", floor(color.r * 255 + 0.5), floor(color.g * 255 + 0.5), floor(color.b * 255 + 0.5)) or UNKNOWN
end

-- "3:05 pm", or "15:05" for those who have the game's clock like that
local function Clock(at)
  if GetCVar and GetCVar("timeMgrUseMilitaryTime") == "1" then
    return date("%H:%M", at)
  end

  return (gsub(lower(date("%I:%M %p", at)), "^0", ""))
end

-- a click on an address copies it
local function Web(text)
  return (gsub(text, "%S+", function(word)
    if not find(word, "|", 1, true) and (find(word, "^https?://%S") or find(word, "^www%.%S") or find(word, "^discord%.gg/%S")) then
      return "|cff8fc7ff|H" .. WEB .. word .. "|h" .. word .. "|h|r"
    end
  end))
end

-- Ebonhold's server lets no links of its own kind through, so an Echo is sent as a code, {echo:number:quality}, and whoever reads it makes a link of that. Ebonhold's addon does that for the game's chat, but its
-- blue for the rare ones is too dark in here. The game itself knows what to do with a click on such a link.
local DARK = { ffffff = 0, ["19ff19"] = 1, ["0066ff"] = 2, cc66ff = 3, ff8000 = 4 }

local function Echo(id, quality, name)
  name = name or GetSpellInfo(tonumber(id))

  return name and BN.Echoes.Color("|Hecho:" .. id .. "|h[" .. name .. "]|h", tonumber(quality)) or nil
end

local function Links(text)
  if find(text, "{echo:", 1, true) then
    text = gsub(text, "{echo:(%d+):?(%d*)}", function(id, quality) return Echo(id, quality) end)
  end

  if find(text, "|Hecho:", 1, true) then
    text = gsub(text, "|cff(%x%x%x%x%x%x)|Hecho:(%d+)|h%[(.-)%]|h|r", function(color, id, name) return DARK[lower(color)] and Echo(id, DARK[lower(color)], name) or nil end)
  end

  return text
end

-- What somebody has said, with everything in it that one can click on. plain: for copying, where a shared build keeps its code.
local function Said(line, plain)
  if plain then
    return Links(line.text)
  end

  local text = Web(BN.Links.Dress(Links(line.text), line.who == "me" and BN.name or line.name))

  return BN.opt.emojis and BN.Emojis.Dress(text, true) or text
end

-- What stands there for him: your own name for somebody whose talk goes on with all characters, or else the character's
local function Called(line)
  local person = line.who == "them" and not Chat.IsGroup(line.from or "") and BN.People.Of(line.name)

  return person and person.called or line.name
end

local function Name(line)
  return "|H" .. NAME .. line.name .. "|h" .. Called(line) .. "|h"
end

-- Who has said it: the green bull if he has this addon, too, Ebonhold's picture for his prestige, his name, and the Torment that he was on
local function Who(line, name)
  return (line.who == "me" and (BN.Badge.On() and BN.Badge.Is(BN.name) and BN.Badge.Mark(true) or "") or BN.Bull(line.name, true)) .. Chat.Rank(line.name, true) .. Hex(line.class) .. name .. "|r" .. (line.torment and " " .. RED .. "[Torment " .. MooLadder.Roman(line.torment) .. "]|r" or "")
end

-- the color that the game gives to a kind of chat
local function Info(key)
  local info = ChatTypeInfo and ChatTypeInfo[Chat.Kind(key)]

  return info and info.r and info or nil
end

-- before: what the clock said at the line before. The same time isn't written twice. plain: for copying, so every line has it.
local function Words(key, line, before, plain)
  local clock = Clock(line.at)
  local time = plain and "[" .. clock .. "] " or clock ~= before and "|cff8a7f90|H" .. COPY .. line.at .. "|h" .. clock .. "|h|r " or ""
  local group = Chat.IsGroup(line.from)

  if line.kind == "raw" then
    return time .. line.text
  elseif line.who == "game" then
    return time .. "|cffa79cae" .. BN.Tongue(line.text) .. "|r"
  end

  -- "Main" says where each line is from. A click on that opens its tab.
  if key == "#main" then
    if not group then
      return time .. (line.who == "me" and BN.Speak("To %s", "|H" .. NAME .. line.from .. "|h" .. Hex(Chat.Class(line.from)) .. BN.People.Called(line.from) .. "|r|h") or BN.Speak("%s whispers", Who(line,
        Name(line)))) .. ": " .. Said(line, plain)
    elseif line.from ~= "#say" then
      time = time .. "|H" .. KEY .. line.from .. "|h[" .. (Chat.IsChannel(line.from) and Chat.Title(line.from) or BN.Tongue(Chat.Title(line.from))) .. "]|h "
    end
  end

  if line.kind == "sentence" then
    return time .. line.text
  elseif line.kind == "emote" then
    local text = Links(line.text)

    return time .. (line.who == "me" and "" or BN.Bull(line.name, true)) .. Chat.Rank(line.name, true) .. "|H" .. NAME .. line.name .. "|h" .. line.name .. "|h " .. (BN.opt.emojis and not plain and BN.Emojis.Dress(text, true) or text)
  elseif line.who == "me" then
    return time .. Who(line, BN.Tongue("You")) .. ": " .. (key == "#main" and Said(line, plain) or "|cffc9bfd6" .. gsub(Said(line, plain), "|r", "|r|cffc9bfd6") .. "|r")
  end

  return time .. Who(line, Name(line)) .. ": " .. Said(line, plain)
end

-- A line onto the screen. What the game says keeps its color, and in "Main" everything has the one that the game gives it.
local function Put(talk, key, line, before)
  local color = line.color or line.kind == "yell" and YELL or (line.kind == "emote" or line.kind == "sentence") and EMOTE
  local info = not color and key == "#main" and Info(line.from)

  talk:AddMessage(Words(key, line, before), color and color[1] or info and info.r or 0.98, color and color[2] or info and info.g or 0.94, color and color[3] or info and info.b or 0.88)
end

local function Day(at)
  return date("%Y%j", at) == date("%Y%j") and BN.Tongue("Today") or BN.Day(at, true)
end

-- the beginning of a line, without colors and links
local function Short(text, most)
  text = gsub(gsub(gsub(text, "|H.-|h(.-)|h", "%1"), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")

  if #text <= most then
    return text
  end

  -- not in the middle of a letter that has several bytes
  return (gsub(gsub(sub(text, 1, most), "[\192-\255][\128-\191]*$", ""), "%s+$", "")) .. "..."
end

local KEPT = "Messages here may be saved to help with bug reports."      -- see HerdLog.lua

-- writes the whole talk
local function Fill(view)
  local talk, lines = view.talk, current and Chat.Lines(current) or {}
  local first, last = max(1, #lines - (later[current] or OLDER) + 1), nil

  talk:Clear()

  -- whoever writes in there should know it
  if current == "#herd" and lines[1] then
    talk:AddMessage("|cff8a7f90" .. BN.Tongue(KEPT) .. "|r")
  end

  if first > 1 then
    talk:AddMessage(format("|cff8fc7ff|H%s1|h%s|h|r", OLD, BN.Tongue(BN.Plural(first - 1, "more line") .. " from before, click here")))
  end

  for index = first, #lines do
    local line = lines[index]
    local day = Day(line.at)

    if day ~= last then
      last, view.clock = day, nil
      talk:AddMessage(UI.GREY .. day .. "|r")
    end

    Put(talk, current, line, view.clock)
    view.clock = Clock(line.at)
  end

  view.day, view.key, view.filled = last, current, true
  talk:ScrollToBottom()
end

-- The talk that's open the way one can copy it, without colors, links and pictures: { text, when that was said }, and how many lines the talk has
function BN.ChatPlain()
  local lines, list, last = current and Chat.Lines(current) or {}, {}, nil

  for index = max(1, #lines - (later[current] or OLDER) + 1), #lines do
    local line = lines[index]
    local day = Day(line.at)

    if day ~= last then
      last = day
      list[#list + 1] = { day }
    end

    list[#list + 1] = { BN.Bare(Words(current, line, nil, true)), line.at }
  end

  return list, #lines
end

-- the line of Moo Chat that you're writing in right now, or nil
function BN.ChatFocus()
  for _, view in ipairs(views) do
    if view.box:HasFocus() then
      return view.box
    end
  end
end

-- the player whom the line goes to, or nil in a chat with many
function BN.ChatPartner()
  return current and not Chat.IsGroup(current) and current or nil
end

-- a click on a name opens the talk with him, a right-click has a menu, see NameMenu.lua. With Shift it goes into the line that you're writing.
local function Name(name)
  local box = IsShiftKeyDown() and BN.ChatFocus()

  if box then
    box:Insert(name)
  elseif name ~= BN.name then
    BN.OpenTalk(name, true)
  end
end

-- a name that the game has written. Everything else is the game's business, like who somebody is, with Shift, while nobody writes.
local function Player(link, button)
  local name = button ~= "RightButton" and Chat.Name(match(link, "^player:([^:]+)") or "")

  if name and (IsShiftKeyDown() and BN.ChatFocus() or not IsShiftKeyDown() and name ~= BN.name) then
    Name(name)

    return true
  end
end

local linkedAt                          -- when somebody has clicked a link

local function OnLink(talk, link, text, button)
  linkedAt = GetTime()

  if sub(link, 1, #COPY) == COPY then
    for _, view in ipairs(views) do
      if view.talk == talk then
        BN.CopyChat(view, true, tonumber(sub(link, #COPY + 1)))
      end
    end
  elseif sub(link, 1, #WEB) == WEB then
    UI.CodeBox("Copy the address", "Ctrl+C copies it. I can't open it from here, the game doesn't allow that. Only open what you trust.", sub(link, #WEB + 1))
  elseif sub(link, 1, #NAME) == NAME then
    local name = sub(link, #NAME + 1)

    if button == "RightButton" then
      BN.NameMenu(talk, name, BN.People.Key(name))
    else
      Name(name)
    end
  elseif sub(link, 1, #KEY) == KEY then
    BN.OpenTalk(sub(link, #KEY + 1), true)
  elseif sub(link, 1, #OLD) == OLD then
    later[current] = (later[current] or OLDER) + 100

    for _, view in ipairs(views) do
      view.filled = false
    end

    BN.Changed()
  elseif match(link, "^bnbuild:") or match(link, "^bnmacro:") then
    local kind, from, sign = match(link, "^bn(%a+):([^:]*):(%w+)")
    local box = IsShiftKeyDown() and BN.ChatFocus()

    if box then
      box:Insert(BN.Links.Plain(text))
    else
      (kind == "build" and BN.Links or BN.Macros).Open(sign, from, match(text or "", "%[(.-)%]"))
    end
  elseif match(link, "^bnmoo:") then
    local box = IsShiftKeyDown() and BN.ChatFocus()

    if box then
      box:Insert(BN.Links.Plain(text))
    else
      BN.LinkTo.Open(sub(link, 7))
    end
  elseif match(link, "^bnmap:") then
    local box = IsShiftKeyDown() and BN.ChatFocus()

    if box then
      box:Insert(BN.Links.Plain(text))
    else
      BN.Coords.Open(sub(link, 7))
    end
  elseif match(link, "^bnlater:") then
    BN.Later.Drop(match(link, "^bnlater:([^:]+):(%d+)"), tonumber(match(link, "(%d+)$")))
  elseif match(link, "^bnperson:") then
    local word, name = match(link, "^bnperson:(%a+):(.+)$")

    BN.People.Answer(name, word == "yes")
  elseif match(link, "^bnseal:") or match(link, "^bnherd:") or match(link, "^bnrank:") then
    return                              -- those only have a tooltip
  elseif BN.Emojis.Sign(link) then
    local box = IsShiftKeyDown() and BN.ChatFocus()

    if box then
      box:Insert(BN.Emojis.Sign(link) .. " ")
    end
  elseif not Player(link, button) then
    local name, line = match(link, "^player:([^:]+):?(%d*)")

    if name and button == "RightButton" then
      BN.NameMenu(talk, name, BN.People.Key(name), tonumber(line))
    else
      SetItemRef(link, text, button)
    end
  end
end

-- the mouse is on a link: what it's about, without a click
local TIPS = { item = "item", spell = "spell", echo = "spell", enchant = "enchant", talent = "talent", glyph = "glyph", achievement = "achievement", quest = "quest" }

-- The game only says that the mouse has left a link when the link is still there. Once its line has moved on, or the talk has gone or lies under another window, that never comes, and the tooltip hung on the
-- cursor for good (Moophisto, January 1, 2027). So it's looked after while it's open.
local pointed                           -- { talk, x, y }: the link with its tooltip open, and where the mouse was when the lines under it moved

local function Unpoint()
  if pointed and GameTooltip:GetOwner() == pointed.talk then
    GameTooltip:Hide()
  end

  pointed = nil
  BN.Emojis.Unpoint()
end

-- the lines of this talk have moved. While the mouse rests, the tooltip can still be read.
local function Stirred(talk)
  if pointed and pointed.talk == talk and not pointed.x then
    pointed.x, pointed.y = GetCursorPosition()
  end
end

-- whether another window lies between the mouse and the talk
local function Covered(talk)
  local focus = GetMouseFocus()

  while focus and focus ~= talk do
    if focus == UIParent or focus == WorldFrame then
      return true
    end

    focus = focus.GetParent and focus:GetParent()
  end

  return false
end

local function Pointing()
  if not pointed then
    return
  end

  local talk, x, y = pointed.talk, GetCursorPosition()

  if not GameTooltip:IsShown() or GameTooltip:GetOwner() ~= talk then
    pointed = nil                       -- somebody else has it by now
  elseif not talk:IsVisible() or not MouseIsOver(talk) or Covered(talk) or pointed.x and abs(x - pointed.x) + abs(y - pointed.y) > 2 then
    Unpoint()
  end
end

local function OnPoint(talk, link)
  -- a tauren has a window of its own, which looks after itself
  if BN.Emojis.Sign(link) then
    Unpoint()
    BN.Emojis.Point(talk, link)

    return
  end

  BN.Emojis.Unpoint()
  pointed = { talk = talk }

  local kind, rest = match(link, "^(%a+):(.+)$")

  if TIPS[kind] then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    GameTooltip:SetHyperlink(TIPS[kind] .. ":" .. rest)
    GameTooltip:Show()
  elseif kind == "bnseal" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    BN.Badge.Tip(GameTooltip)
    GameTooltip:Show()
  elseif kind == "bnmoo" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    BN.LinkTo.Tip(GameTooltip, rest)
    GameTooltip:Show()
  elseif kind == "bnmap" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    BN.Coords.Tip(GameTooltip, rest)
    GameTooltip:Show()
  elseif kind == "bnname" or kind == "player" then
    local name = Chat.Name(match(rest, "^[^:]+") or "")

    if name then
      GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
      BN.NameTip.Fill(GameTooltip, name)
      GameTooltip:Show()
    end
  elseif kind == "bnrank" then
    local rank, name = match(rest, "^(%d+):(.+)$")

    if rank then
      GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
      BN.NameTip.Rank(GameTooltip, name, tonumber(rank))
      GameTooltip:Show()
    end
  elseif kind == "bnherd" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    BN.BullTip(GameTooltip, rest)
    GameTooltip:Show()
  elseif kind == "bncopy" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    GameTooltip:AddLine(BN.Tongue("Click: marks this line, so that you can copy it"), 0.85, 0.8, 0.86)
    GameTooltip:Show()
  elseif kind == "bnbuild" or kind == "bnmacro" then
    GameTooltip:SetOwner(talk, "ANCHOR_CURSOR")
    GameTooltip:AddLine(BN.Tongue(kind == "bnbuild" and "A build" or "A macro"), 1, 0.83, 0.45)
    GameTooltip:AddLine(BN.Tongue(kind == "bnbuild" and "Click: opens it, with Echoes, talents, affixes and gear.\nShift-click: into the line that you're writing." or
      "Click: shows all of it, and there you can add it to yours.\nShift-click: into the line that you're writing."), 0.85, 0.8, 0.86, true)
    GameTooltip:Show()
  end
end

-- the talk with somebody has changed in the middle, so it's written once more
function BN.ChatRefill(key)
  for _, view in ipairs(views) do
    view.filled = view.filled and key ~= nil and view.key ~= key
  end

  BN.Changed()
end

local function Look(view)
  return view.frame:IsVisible() and true or false
end

-- All characters of a player in one talk, see People.lua

-- the names, typed in by hand
local function TypeNames(name)
  UI.CodeBox(format("All characters of %s", name), format("Type in the other characters of %s, with spaces between them. Your messages go to the one that's online then.", name), nil, "That's all", function(text)
    BN.People.Type(name, text)
  end)
end

-- The window about somebody who's one talk with all characters: which ones there are, and what you call him yourself. A click on a character takes its name for that.
local WIDE, EACH, ROWS = 330, 20, 7     -- how wide it is, how high a line, and so many lines of two names each
local person

local function Characters()
  person = UI.Popup("BullNecessitiesPerson", WIDE, 200)
  person.title = UI.Line(person, "GameFontNormal", 18, -16, WIDE - 58)
  person.what = UI.Line(person, "GameFontHighlightSmall", 18, -40, WIDE - 36)
  person.what:SetText("What you call this person. Only you see it.")

  local function Save()
    BN.People.Call(person.key, person.field:GetText())
    person:Refresh()
  end

  person.field = UI.Input(person, 18, -56, WIDE - 36 - 66, 20, "", nil, Save)
  person.save = UI.Button(person, "Save", WIDE - 18 - 60, -56, 60, Save, "main", 20)
  person.rows = {}

  for index = 1, 2 * ROWS do
    local row = UI.Button(person, "", 18 + (index - 1) % 2 * ((WIDE - 36) / 2 + 2), -86 - floor((index - 1) / 2) * (EACH + 2), (WIDE - 36) / 2 - 2, function(self)
      person.field:Write(self.name)
      Save()
    end, "quiet", EACH)

    UI.Tip(row, function() return row.name end, function()
      return (row.sure and "" or BN.Tongue("This one is only on the other addon's list and hasn't been online since. Nothing that you write goes there before it has shown that it belongs to this player.") .. "\n\n")
        .. BN.Tongue("Click: call this person by the name of this character.")
    end)
    person.rows[index] = row
  end

  person.note = UI.Label(person, "GameFontHighlightSmall", 18, 0, WIDE - 36)
  person.note:SetTextColor(0.75, 0.7, 0.77)
  person.add = UI.Button(person, "Add one", 18, 0, 92, function()
    person:Hide()
    TypeNames(person.key)
  end, "plain", 24)
  person.part = UI.Button(person, "Unlink", 119, 0, 92, function()
    person:Hide()
    BN.People.Part(person.key)
  end, "danger", 24)
  person.close = UI.Button(person, "x", WIDE - 34, -10, 22, function() person:Hide() end, "quiet", 22)
  UI.Tip(person.close, "Close")

  function person:Refresh()
    local list = BN.People.All(self.key)
    local rows = min(ROWS, floor((#list + 1) / 2))
    local y = -86 - rows * (EACH + 2) - 6

    BN.Verbatim(self.title, BN.Speak("All characters of %s", BN.People.Called(self.key)))
    self.field:Write(BN.People.Called(self.key))

    for index, row in ipairs(self.rows) do
      local one = list[index]

      UI.Show(row, one)

      if one then
        row.name, row.sure = one.name, one.sure
        row:Words((one.sure and Hex(one.class) or "|cff8c8690") .. one.name .. "|r" .. (one.on and " " .. UI.GREEN .. BN.Tongue("online") .. "|r" or ""))
      end
    end

    self.note:SetText((#list > #self.rows and BN.Speak("And %d more.", #list - #self.rows) .. " " or "") .. BN.Tongue(BN.People.Agreed(self.key) and "New ones come in by themselves." or
      "You've typed these in yourself."))
    self.note:ClearAllPoints()
    self.note:SetPoint("TOPLEFT", 18, y)
    y = y - floor(self.note:GetHeight() + 0.5) - 10

    for index, button in ipairs({ self.add, self.part }) do
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", 18 + (index - 1) * 101, y)
    end

    self:SetHeight(-y + 24 + 16)
  end
end

local function Alts(name)
  if BN.People.Of(name) then
    if not person then
      Characters()
    end

    person.key = name
    person:Refresh()
    person:Show()
    person:Raise()
    return
  end

  UI.Ask(format("Reach %s on all characters?", name), format("Your messages go to whichever character of %s is online, and this talk is there on all of your own characters. %s gets a small question. After a yes you both see the names of "
    .. "each other's characters on this realm.\n\nWithout the addon on the other side you can type in the names yourself.", name, name), format("Ask %s", name), function() BN.People.Ask(name) end, "Cancel", nil, nil, nil,
    { "Type them in", function() TypeNames(name) end })
end

-- the talks that you've had open, the last one first, also after a logout
local function Had()
  return BN.Under(BN.me, "chattabs")
end

local function Remember(key)
  local list = Had()

  for index = #list, 1, -1 do
    if list[index] == key then
      table.remove(list, index)
    end
  end

  table.insert(list, 1, key)
  list[TABS + 1] = nil
end

-- the player who has written last, or who you've written to
local function Newest()
  for _, one in ipairs(Chat.List()) do
    if not one.group then
      return one.key
    end
  end
end

-- the talk that you've had open last, also before a logout, or nil
local function Before()
  for _, key in ipairs(Had()) do
    if type(key) == "string" and (Chat.Writes(key) or BN.opt.chatgroups and (key == "#main" or key == "#game")) and (Chat.IsGroup(key) or Chat.Lines(key)[1]) then
      return key
    end
  end

  return Newest()
end

-- Where you were last, as long as one can write there right now. Whoever has never opened a talk doesn't write to a group just like that, only to those who stand around him.
local function Last()
  for _, key in ipairs(Had()) do
    if type(key) == "string" and Chat.Writes(key) and (Chat.IsGroup(key) or Chat.Lines(key)[1]) then
      return key
    end
  end

  return Newest() or BN.opt.chatgroups and "#say" or nil
end

-- Another talk. What you've begun to write stays with the one that it was meant for, so that it never goes to somebody else.
local function Switch(key)
  if key then
    Remember(key)
  end

  if key == current then
    return
  end

  -- "Main" and "Game" begin with the one that you were in before
  aim = nil

  for _, view in ipairs(views) do
    if current and Look(view) then
      drafts[current] = view.box:GetText()
    end
  end

  current, touched = key, GetTime()
  BN.Pitch.Follow(key)

  for _, view in ipairs(views) do
    view.box:Write(key and drafts[key] or "")
  end
end

-- Back to the chat with everybody. Whoever sits in a talk with one player for hours doesn't see any more what's said around him (Moophisto's own wish).
local function Homeward()
  if current and not Chat.IsGroup(current) and BN.opt.chatgroups then
    Switch("#main")
    BN.Changed()
  end
end

-- has that been so quiet that it's time to go? Never while you write, or while the mouse is in there.
local function Quiet()
  if BN.opt.chatback ~= "time" or not current or Chat.IsGroup(current) then
    return
  end

  for _, view in ipairs(views) do
    if Look(view) and (view.box:HasFocus() or strtrim(view.box:GetText()) ~= "" or MouseIsOver(view.frame)) then
      touched = GetTime()
    end
  end

  if GetTime() - touched > (tonumber(BN.opt.chatquiet) or 5) * 60 then
    local name = BN.People.Called(current)

    Homeward()

    if not BN.db.wenthome then
      BN.db.wenthome = true
      BN.Say("Your talk with %s was quiet for a while, so Moo Chat is back in Main. You can change that on the page Moo Chat, under Choices.", name)
    end
  end
end

-- how it is with the talks that you've been in
BN.ChatHome = Homeward

local function Pick(key)
  Switch(key)
  BN.Changed()
end

-- out of a talk: back to Main, or where there's none of that, to no talk at all. What was written stays.
local function Leave()
  Switch(BN.opt.chatgroups and "#main" or nil)
  BN.Changed()
end

-- deletes a talk, after a question
local function Forget(key)
  UI.Ask("Delete this talk?", format("Everything that you and %s have written goes away, for good.", key), "Delete it", function()
    Chat.Forget(key)

    drafts[key] = nil

    if current == key then
      current = nil

      for _, one in ipairs(views) do
        one.box:Write("")
      end
    end

    for _, one in ipairs(views) do
      one.filled = false
    end
  end, "Keep it", true)
end

-- What's said around you, the last lines of it: nearby, your guild, your group and the world chat. No whispers, because a lively talk would only show itself there, and nothing that the game says.
local function Around(count)
  local lines, list = Chat.Lines("#main"), {}

  for index = #lines, 1, -1 do
    local line = lines[index]

    if #list < count and line.from and line.from ~= "#game" and Chat.IsGroup(line.from) then
      table.insert(list, 1, line)
    end
  end

  return list
end

-- Who gets what you write: the one whose talk is open. "Main" and "Game" are only for reading, so there it's the one that you were in last, and you stay where you are.
local function Target()
  if Chat.Writes(current) then
    return current
  elseif current == "#main" or current == "#game" then
    aim = Chat.Writes(aim) and aim or Last()

    return aim
  end
end

local function Tint(key)
  local info = Info(key)

  return info and format("|cff%02x%02x%02x", floor(info.r * 255 + 0.5), floor(info.g * 255 + 0.5), floor(info.b * 255 + 0.5)) or UI.GOLD
end

local MARK = 20                         -- room at the end of that line for the mark that shows whether he has this addon, too

-- what stands at the end of that line: the mark, and before it how many letters it has so far
local function Ends(view)
  local room = view.mark and view.mark:IsShown() and MARK or 0

  view.count:ClearAllPoints()
  view.count:SetPoint("TOPRIGHT", -1 - room, -1)
  view.box:SetTextInsets(view.before or 6, (view.after or 6) + room, 0, 0)
end

-- at the beginning of it it always says who's going to read it
local function Aim(view, key)
  local text = key and (Chat.IsGroup(key) and Tint(key) .. (Chat.IsChannel(key) and Chat.Title(key) or BN.Tongue(Chat.Title(key))) or Hex(Chat.Class(key)) .. BN.People.Called(key)) .. "|r:" or ""

  if view.aimed == text then
    return
  end

  view.aimed = text
  view.to:SetWidth(0)
  BN.Verbatim(view.to, text)

  local wide = min(110, max(1, view.to:GetStringWidth() + 2))

  view.to:SetWidth(wide)
  view.before = wide + 10
  Ends(view)
  view.box.hint:ClearAllPoints()
  view.box.hint:SetPoint("TOPLEFT", wide + 12, -6)
  view.box.hint:SetWidth(max(1, view.box:GetWidth() - wide - 18 - MARK))
end

-- the last tab isn't a chat: it opens the list with everybody's builds
local BUILDS = "#builds"
local GLOW = 0.24                       -- how bright something new is when it doesn't get brighter and darker any more

-- does it light up, and does it move? at: when the last line came
-- always: it goes on until you've read it, because somebody may wait for help there
local function Lights(count, at, always)
  local on = count > 0 and BN.opt.chatflash

  return on, on and (always or time() - (at or 0) < LIT)
end

-- a shape with round ends that fills its frame
local function Pill(frame, layer, high, tone, alpha)
  local piece = UI.Soft(frame, layer)

  if rawget(piece, "Bend") then
    piece:Bend(high)
  end

  return Skin.Fill(piece, tone, alpha)
end

local ONE, WIDER = 14, 19               -- how wide that is with one digit, and with two

-- how many are new: a small golden pill with a dark number, like the one on the doors. number:Count(12) shows it, and number:Count(0) hides it.
local function Number(parent)
  local number = CreateFrame("Frame", nil, parent)

  number:SetWidth(ONE)
  number:SetHeight(13)
  number.back = Pill(number, nil, 13, "gold")
  number.words = UI.Line(number, "GameFontHighlightSmall", 0, 0, 20, "CENTER")
  number.words:ClearAllPoints()
  number.words:SetPoint("CENTER", 0.5, 0)

  function number:Count(count)
    UI.Show(self, count > 0)
    self:SetWidth(count > 9 and WIDER or ONE)
    self.words:SetText(count > 99 and "99" or count > 0 and count or "")
  end

  return number
end

-- The tabs, as many lines of them as they need. Returns how high all of them are.
local function Tabs(view, list)
  local sign = tostring(view.wide)

  for _, one in ipairs(list) do
    -- how many are new stands inside of the tab, right of the word, so the tab is wider for as long as it's there
    one.new = one.key ~= current and one.unread or 0
    one.more = one.new > 9 and WIDER or one.new > 0 and ONE or 0
    sign = sign .. (Chat.IsChannel(one.key) and one.title or BN.Tongue(one.title)) .. one.more .. ";"
  end

  if view.sign ~= sign then
    view.sign = sign

    local widths = {}

    for index, one in ipairs(list) do
      local tab = view.tabs[index]

      if not tab then
        tab = UI.Button(view.frame, "", 0, 0, 40, function(self)
          if self.key == BUILDS then
            BN.OpenPage("friends", "builds")
          else
            Pick(self.key)
          end
        end, "tab", TAB)
        tab.under = tab:CreateTexture(nil, "OVERLAY")
        Skin.Fill(tab.under, "gold")
        tab.under:SetPoint("BOTTOMLEFT", 8, 0)
        tab.under:SetPoint("BOTTOMRIGHT", -8, 0)
        tab.under:SetWidth(1)
        tab.under:SetHeight(2)
        -- something new: a small sign says how much, and the tab of The Herd lights up, too
        tab.glow = Pill(tab, "BORDER", TAB, "gold")
        tab.glow:SetAlpha(GLOW)
        tab.sign = Number(tab)
        tab.sign:SetPoint("RIGHT", -5, 0)
        tab.sign:SetFrameLevel(tab:GetFrameLevel() + 2)
        view.tabs[index] = tab
        UI.Tip(tab, function() return tab.key == BUILDS and "Builds" or Chat.Title(tab.key) end, function()
          return tab.key == BUILDS and "What everybody plays who has this addon: search it, sort it, and look at each of them." or Chat.About(tab.key)
        end)

        -- in the small window they're where other windows have their bar, so one can take it by them
        if view.bar then
          tab:RegisterForDrag("LeftButton")
          tab:SetScript("OnDragStart", function() window:GetScript("OnDragStart")(window) end)
          tab:SetScript("OnDragStop", function() window:GetScript("OnDragStop")(window) end)
        end
      end

      tab.key = one.key
      tab.label:SetWidth(0)

      -- the names of channels are the game's
      if Chat.IsChannel(one.key) then
        BN.Verbatim(tab.label, one.title)
      else
        tab:Words(one.title)
      end

      widths[index] = tab.label:GetStringWidth()
    end

    -- puts them next to each other, with so much room around each word, and says how many lines it took
    local function Lay(air)
      local left, right = view.bar and view.bar[1] or 0, view.bar and view.bar[2] or 0
      local x, lines = left, 1

      for index = 1, #list do
        local more = list[index].more
        local wide = floor(widths[index] + air) + more

        if x + wide > view.wide - right and x > left then
          x, lines, left, right = 0, lines + 1, 0, 0
        end

        view.tabs[index]:Wide(wide, TAB)
        view.tabs[index].label:SetWidth(wide - more - 8)
        view.tabs[index]:ClearAllPoints()
        view.tabs[index]:SetPoint("TOPLEFT", x, (1 - lines) * (TAB + 2))
        x = x + wide + 2
      end

      return lines
    end

    local lines = Lay(AIR)

    if lines > 1 then
      local fewer = Lay(LESS)

      if fewer == lines then
        Lay(AIR)
      end

      lines = fewer
    end

    -- the small window has its buttons in that line, so it's there without any tab, too
    view.lines = (list[1] or view.bar) and lines or 0
  end

  for index, tab in ipairs(view.tabs) do
    local one = list[index]

    UI.Show(tab, one)

    if one then
      tab:Look(one.key == current and "tabon" or one.key == "#herd" and "tabherd" or "tab")
      UI.Show(tab.under, one.key == current)

      local new = one.new
      local herd = one.key == "#herd"
      -- only The Herd has a golden ground. For all others the number and the brighter word are enough.
      local on, moves = Lights(herd and new or 0, one.at, true)

      UI.Show(tab.glow, on)
      UI.Pulse(tab.glow, moves, 0, 0.42, GLOW)
      tab.sign:Count(new)
      Skin.Ink(tab.sign.words, "ongold")
      Skin.Ink(tab.label, (new > 0 or one.key == current) and "ink" or herd and "goldink" or "soft")
    end
  end

  return view.lines > 0 and view.lines * (TAB + 2) + 3 or 0
end

-- "(playing as Milkshake)" behind the name of somebody who's one talk with all characters, or on a line of its own under it when there's no room for that
local function Playing(view, text)
  local wide, down = view.title:GetStringWidth() + (view.seal:IsShown() and 24 or 0), view.talk:AtBottom()

  view.as:SetText(text ~= "" and "(" .. text .. ")" or "")

  local under = text ~= "" and wide + 6 + view.as:GetStringWidth() > view.title:GetWidth()

  if under ~= (view.under or false) then
    view.under = under
    view:Fit(view.wide, view.high)

    if down then
      view.talk:ScrollToBottom()
    end
  end

  view.as:ClearAllPoints()

  if under then
    view.as:SetPoint("TOPLEFT", view.title, "BOTTOMLEFT", 0, -1)
  else
    view.as:SetPoint("LEFT", view.title, "LEFT", wide + 6, -1)
  end
end

local function Refresh(view)
  if not Look(view) then
    return
  end

  local searching = view.words ~= ""
  local all = Chat.List()
  local found, list, tabs = searching and Chat.List(view.words) or all, {}, {}
  local name = searching and BN.People.Key(Chat.Name(view.words))
  local chosen

  -- the first time that it's open: the talk that you had last, if there is one
  if not current then
    Switch(Before() or BN.ChatOnly() and "#main" or nil)
  end

  for _, one in ipairs(all) do
    tabs[#tabs + 1] = one.group and one or nil
  end

  -- the groups have their tabs. Whoever searches finds them in the list, too.
  for _, one in ipairs(found) do
    if searching or not one.group then
      list[#list + 1] = one
    end
  end

  -- a name that you haven't talked to yet
  if name and #name > 1 then
    local there = false

    for _, one in ipairs(list) do
      there = there or one.key == name
    end

    if not there then
      list[#list + 1] = { key = name, title = name, fresh = true, unread = 0, last = "Write to " .. name }
    end
  end

  if current then
    Chat.Seen(current)
  end

  -- "Main" shows what your groups say, so that's read, too. Only The Herd goes on flashing: a question there is easily lost between all the other lines.
  for _, one in ipairs(current == "#main" and tabs or {}) do
    if one.key ~= "#herd" and Chat.InMain(one.key) then
      Chat.Seen(one.key)
      one.unread = 0
    end
  end

  for _, one in ipairs(list) do
    if one.key == current then
      chosen, one.unread = one, 0
    end
  end

  if tabs[1] and BN.HasPage("friends") then
    tabs[#tabs + 1] = { key = BUILDS, title = "Builds", unread = 0 }
  end

  local high = Tabs(view, tabs)
  local group, target = current and Chat.IsGroup(current), Target()
  local player = current ~= nil and not group
  -- the last lines of Main, for whoever is in a talk with one player. Not in a window that's too low for both.
  local peeks = player and BN.opt.chatpeek and BN.opt.chatgroups and view.high - high > 170 or false

  -- The line with a name and what one can do there is only for a talk with a player. Which tab is open, the tab itself says.
  if high ~= view.top or player ~= view.headed or peeks ~= view.peeks then
    view.top, view.headed, view.peeks = high, player, peeks
    view:Fit(view.wide, view.high)
  end

  -- what a low window leaves out comes with the mouse, and for a player his levels
  for _, one in ipairs(not view.thin and list or {}) do
    local short = view.low and not one.fresh and (one.last or "") ~= ""

    if short or not one.group then
      local function Head(tooltip)
        local as = not one.group and BN.People.As(one.key) or ""

        tooltip:SetText(one.title, 1, 0.82, 0.4)

        if not short then
          return
        end

        if as ~= "" then
          tooltip:AddLine(as, 0.56, 0.86, 0.6)
        end

        if one.unread > 0 then
          tooltip:AddLine(BN.Speak("%d new", one.unread), 1, 0.62, 0.3)
        end

        tooltip:AddLine(Short(Links(one.last), 220), 0.9, 0.87, 0.82, 1)
      end

      one.hover = one.group and Head or function(tooltip)
        BN.NameTip.Fill(tooltip, one.key, Head)
      end
    end
  end

  view.list.selected = chosen
  view.list:Set(list, searching and "Nobody by that name, and nobody said that." or "Nobody has written to you yet.")
  view.split:Tell(list)
  UI.Show(view.title, player)
  UI.Show(view.box, target)
  UI.Show(view.send, target)
  UI.Show(view.own, target)
  UI.Show(view.faces, target and BN.opt.emojis)
  UI.Show(view.peek, peeks)
  UI.Show(view.log, current == "#herd" and BN.HerdLog.On())

  if peeks then
    local lines = Around(view.peekrows)

    for index, label in ipairs(view.peek.lines) do
      local line = lines[index]
      local info = line and (line.kind == "yell" and YELL or Info(line.from))

      UI.Show(label, index <= view.peekrows)
      BN.Verbatim(label, line and Words("#main", line) or index == 1 and UI.GREY .. BN.Tongue("Nobody around you has said anything yet.") .. "|r" or "")
      label:SetTextColor(info and (info.r or info[1]) or 0.9, info and (info.g or info[2]) or 0.86, info and (info.b or info[3]) or 0.8)
    end
  end
  view.alts:Look(player and BN.People.Of(current) and "on" or "quiet")

  local where = player and BN.People.Where(current)

  local rank = player and Chat.Rank(current) .. Hex(Chat.Class(current)) or ""
  local called = player and BN.People.Called(current) or ""
  local rest = player and "|r" .. (Chat.Away(current) and UI.GREY .. (Chat.Away(current) == "AFK" and "  away" or "  busy") .. "|r" or "") or ""

  -- a long name of your own gets smaller letters, and if that isn't enough, its end goes
  view.title:SetFontObject(MooSize.Font("GameFontNormalLarge"))
  view.title:SetJustifyH("LEFT")
  view.title:SetText(group and Chat.Title(current) or player and rank .. called .. rest or "Moo Chat")

  if #called > LONGEST and view.title:GetStringWidth() > view.title:GetWidth() then
    view.title:SetFontObject(MooSize.Font("GameFontNormal"))
    view.title:SetJustifyH("LEFT")

    for letters = #called - 1, 3, -1 do
      if view.title:GetStringWidth() <= view.title:GetWidth() then
        break
      end

      view.title:SetText(rank .. Short(called, letters) .. rest)
    end
  end

  -- Moophisto's own seal stands behind his name
  view.seal:Put(player and current or nil)
  view.seal:ClearAllPoints()
  view.seal:SetPoint("LEFT", view.title, "LEFT", math.min(view.title:GetWidth() - 18, view.title:GetStringWidth() + 6), 0)
  Playing(view, player and BN.People.As(current) or "")
  Aim(view, target)
  view.mark:Put(player and target and (where or current) or nil)
  Ends(view)
  where = target and BN.People.Where(target)

  local uses = view.mark:IsShown() and (view.mark.has and UI.GREEN .. BN.Tongue("has this addon, too") or UI.GREY .. BN.Tongue("doesn't have this addon")) .. "|r"
  view.box.hint:SetText(not target and "" or where and where ~= target and BN.Speak("Goes to %s", where) or uses or target == "#herd" and "Ask something, or help somebody" or BN.Does("chat") and BN.opt.chatenter and BN.EnterKey and BN.EnterKey() and BN.Speak("Press %s to write", BN.EnterKey()) or "Click here to write")

  -- half a hint is worse than none
  if view.box.hint:GetStringWidth() > view.box.hint:GetWidth() then
    view.box.hint:SetText("")
  end

  local why = current == "#herd" and BN.HerdChat.Why()

  view.gone:SetText(current and not target and (current == "#herd" and "You aren't in The Herd right now." or "You aren't in this group any more.") or "")

  if view.key ~= current or not view.filled then
    Fill(view)
  end

  BN.CopyFresh(view, current, current and #Chat.Lines(current) or 0)
  view.none:SetText(not current and "Whispers show up here, one talk per player.\n\nType a name at the top left to write to somebody, or pick one of the tabs." or #Chat.Lines(current) == 0 and (why or current == "#herd" and
    "Questions about this addon? Ask here, and help others when you know the answer.\n\nThe open book next to the line links any window of this addon: whoever clicks on it lands right there.\n\nMessages here may be saved to help with bug reports." or group and
    "Nothing said since you logged in." or "Nothing yet. Write the first line.") or "")
  UI.Show(view.down, not view.talk:AtBottom())

  if view.talk.Seat then
    view.talk:Seat()
  end
end

-- Commands. They're typed in this line like everything else, so that you see them. Those that say something to somebody only change who the line is for, like in the game: "/g " is your guild,
-- "/w Name " a whisper, "/6 " that channel. The others run when you press Enter. Only casting, targeting and the like don't: the game wants you to do those yourself, in its own line.

local TALKS = { SAY = "#say", GUILD = "#guild", OFFICER = "#officer", PARTY = "#party", RAID = "#raid", BATTLEGROUND = "#battle" }
local OWN = { "LOGOUT", "QUIT" }        -- only from the game's line, besides those that it calls secure
local LOUD = { "YELL", "EMOTE", "RAID_WARNING" }
-- what the button with the open book puts into the line
local SHARED = { { "build", "My build", "What you play right now: Echoes, talents, affixes and gear. Whoever has this addon clicks on the link and sees all of it." }, { "macro", "One of my macros",
  "They see its whole text first, and add it with one click." }, { "window", "A window of this addon",
  "Pick a module, a tab or a setting. Whoever has this addon clicks on the link and is right there, and sees how to get there the next time." }, { "name", "Its name and version", "The same as typing #BN in any chat line: it becomes the name of this addon with the version that you have." }, { "paste", "A longer text", "Something with several lines that you've copied, from outside of the game, too." } }

-- All of that, and before it the places, see Coords.lua. cursor: it opens there, with a head and a last line of its own.
local function Shared(cursor)
  local list = cursor and { { "", UI.GOLD .. BN.Tongue("Share something") .. "|r" } } or {}

  for _, part in ipairs({ BN.Coords.Menu(), SHARED, cursor and { { "", "Cancel" } } or {} }) do
    for _, one in ipairs(part) do
      list[#list + 1] = one
    end
  end

  return list
end

local LETTERS = 240                     -- so many fit into the game's line and through the server

-- Is it one of the game's words for that? They're different in every language: SLASH_GUILD1, SLASH_GUILD2 and so on.
local function Means(word, kind)
  for index = 1, 20 do
    local slash = _G["SLASH_" .. kind .. index]

    if type(slash) ~= "string" then
      return false
    elseif lower(slash) == word then
      return true
    end
  end

  return false
end

-- Who a command is for, and what comes after it. Nothing when it does something else, or isn't complete yet.
local function Stands(text)
  local word, rest = match(text, "^(/%S+)%s(.*)$")

  if not word then
    return
  end

  word = lower(word)

  local number = tonumber(match(word, "^/(%d+)$"))
  local key

  if number then
    key = Chat.Numbered(number)
  elseif Means(word, "WHISPER") or Means(word, "SMART_WHISPER") then
    local who, more = match(rest, "^%s*(%S+)%s(.*)$")

    who = who == "%t" and UnitIsPlayer("target") and UnitName("target") or who

    return Chat.Name(who), more
  elseif Means(word, "REPLY") then
    return Newest(), rest
  end

  for kind, talk in pairs(key and {} or TALKS) do
    if Means(word, kind) then
      key = talk
    end
  end

  if key and Chat.Writes(key) then
    return key, rest
  end
end

-- the line is for somebody else now, and this is what's in it
local function Turn(key, text)
  -- the command isn't something that you've begun to write to the one before
  for _, view in ipairs(views) do
    view.box:Write("")
  end

  if not Chat.IsGroup(key) then
    Chat.Begin(key)
  end

  if current == "#main" or current == "#game" then
    aim = key
  else
    Switch(key)
  end

  for _, view in ipairs(views) do
    view.box:Write(text ~= "" and text or current == key and drafts[key] or "")
  end

  BN.Changed()
end

-- does the game only take this one from its own line?
local function Own(word)
  if IsSecureCmd and IsSecureCmd(word) then
    return true
  end

  for _, kind in ipairs(OWN) do
    if Means(word, kind) then
      return true
    end
  end

  return false
end

-- what of a command others get to read: "/y ", "/me " and "/rw ". Returns which one it is, and the words.
local function Loud(text)
  local word, rest = match(text, "^(/%S+)%s+(.*)$")

  for _, kind in ipairs(word and LOUD or {}) do
    if Means(lower(word), kind) then
      return kind, rest
    end
  end
end

-- How long is it, and how many messages does it take? At the end of the line, and above it as soon as it's more than one.
local function Count(view)
  local text = view.box:GetText()
  local words = sub(text, 1, 1) ~= "/" and text or select(2, Loud(text)) or ""
  local parts, last = Chat.Measure(words)
  local many = parts > 1

  -- a small window needs the room for the words
  local narrow = view.box:GetWidth() < 200

  UI.Show(view.count, parts > 0)
  view.count.words:SetText(narrow and last or format("%d/%d", last, Chat.LONG))
  view.count.words:SetTextColor(unpack((many or last > NEARLY) and WARM or PLAIN))
  view.after = parts > 0 and (narrow and 28 or COUNT) or 6
  Ends(view)

  -- it's only gold with something to send
  if view.send then
    view.send:Look(text ~= "" and "main" or "plain")
    Skin.Fill(view.send.art, text ~= "" and "ongold" or "ink")
  end

  if many ~= view.many then
    local newest = view.talk:AtBottom()

    view.many = many
    view:Fit(view.wide, view.high)

    if newest then
      view.talk:ScrollToBottom()
    end

    BN.Changed()
  end

  view.goes:SetText(many and BN.Speak((strlenutf8 or strlen)(text) >= FULL and "Goes out as %d messages, and no more fits in" or "Goes out as %d messages", parts) or "")
end

-- what to do when the text in the line changes
local function Typed(view, text)
  local named = BN.Spelling.Named(text)
  local fixed = named ~= text and named or BN.Spelling.Typed(view.box, text)

  Count(view)

  if fixed then
    view.box:Write(fixed)
    return
  elseif sub(text, 1, 1) ~= "/" or not find(text, "%s") then
    return
  end

  local key, rest = Stands(text)

  if key then
    Turn(key, rest)
  elseif Own(lower(match(text, "^%S+"))) then
    BN.Command(view, text)
  end
end

-- a command whose line is done
local function Run(view, text)
  Chat.Asks()

  local key = Stands(text .. " ")
  local word, line = lower(match(text, "^%S+")), DEFAULT_CHAT_FRAME.editBox or _G.ChatFrame1EditBox

  -- "/g" or "/w Name" alone: now you can write to them
  if key then
    Turn(key, "")
    view.box:SetFocus()
    return
  end

  view.box:AddHistoryLine(text)

  if Own(word) then
    BN.Command(view, text)

    if not BN.db.toldLine then
      BN.db.toldLine = true
      BN.Say("The game only takes %s from its own line. That's open now, in the same place: press Enter once more.", word)
    end

    return
  end

  for _, one in ipairs(views) do
    one.box:Write("")
  end

  drafts[current or ""] = nil

  local loud, words = Loud(text)

  if loud and #text > LETTERS then
    Chat.Loud(loud, words)
    return
  end

  -- a long one doesn't fit into the game's line, but the one who's meant can have it
  for kind, run in pairs(#text > LETTERS and SlashCmdList or {}) do
    if type(run) == "function" and Means(word, kind) then
      run(strtrim(sub(text, #word + 1)), line)
      return
    end
  end

  -- the game knows best what it means. Its line stays out of sight meanwhile.
  line:SetText(text)

  local ok, trouble = pcall(ChatEdit_SendText, line)

  ChatEdit_OnEscapePressed(line)

  if not ok then
    geterrorhandler()(trouble)
  end
end

local function Send(view)
  local target, text = Target(), view.box:GetText()

  if sub(text, 1, 1) == "/" then
    Run(view, strtrim(text))
    return
  elseif not target or strtrim(text) == "" then
    return
  end

  text = BN.Links.Plain(BN.Spelling.Named(BN.Spelling.Line(text)))

  local ok, why = Chat.Send(target, text)

  if ok then
    view.box:AddHistoryLine(text)
    drafts[current] = nil
    Remember(target)

    -- "Main" stays the one that you were in last
    if current ~= target then
      Remember(current)
    end

    for _, one in ipairs(views) do
      one.box:Write("")
      BN.CopyChat(one, false)
    end

    view.talk:ScrollToBottom()
    touched = GetTime()

    -- a moment later, so that you see your line. "Main" writes on to the same player.
    if BN.opt.chatback == "sent" and not Chat.IsGroup(target) then
      local was = current

      BN.After(1.2, function()
        if current == was and not view.box:HasFocus() and strtrim(view.box:GetText()) == "" then
          Homeward()
        end
      end)
    end
  elseif why then
    BN.Say(why)
  end
end

-- hands a command over to the game's own line, which opens in the place of this one
function BN.Command(view, text)
  view.box:Write("")
  view.box:ClearFocus()
  drafts[current or ""] = nil
  ChatFrame_OpenChat(text)
  BN.LineOver(view)
end

-- Tab in the line: the next one of those that you've talked to
local function Next(view)
  local now, first, take = Target(), nil, false

  for _, one in ipairs(view.ring or {}) do
    if Chat.Writes(one) then
      first = first or one

      if take then
        first = one
        break
      end

      take = one == now
    end
  end

  if not first or first == now then
    return
  elseif current == "#main" or current == "#game" then
    aim = first
  else
    Switch(first)
  end

  BN.Changed()
end

-- The button in the corner of the talk that makes it a text to copy from. Whoever pulls with the mouse over the talk or clicks it with the right button is looking for that, too. Not in a fight: who turns
-- his view there doesn't want to have a text box.
local function Copying(view)
  local talk, x, y, at = view.talk, nil, nil, nil

  local function Open()
    local _, high = talk:GetFont()

    GameTooltip:Hide()
    BN.CopyChat(view, true, nil, (talk.GetCurrentScroll and talk:GetCurrentScroll() or 0) * (high or 12))
  end

  view.copy = UI.Button(view.back, "", 0, 0, 20, Open, "quiet", 20)
  view.copy:SetFrameLevel(talk:GetFrameLevel() + 3)
  view.copy:SetAlpha(0.5)
  view.copy:HookScript("OnEnter", function(self) self:SetAlpha(1) end)
  view.copy:HookScript("OnLeave", function(self) self:SetAlpha(0.5) end)
  UI.Art(view.copy, "Sheets", 3, -3, 14, 14, "OVERLAY")
  -- what was said in The Herd before, only for Moophisto
  view.log = UI.Button(view.back, "Log", 0, 0, 36, function() BN.HerdLog.Toggle() end, "quiet", 20)
  view.log:ClearAllPoints()
  view.log:SetPoint("TOPRIGHT", view.copy, "TOPLEFT", -3, 0)
  view.log:SetFrameLevel(talk:GetFrameLevel() + 3)
  UI.Tip(view.log, "Log", "Everything that was said in The Herd while you were logged in, to search and to copy.")
  UI.Tip(view.copy, "Copy text", "Turns this talk into text that you can mark with the mouse. Ctrl+C copies it, and Ctrl+V pastes it wherever you like, outside of the game, too.\n\nA click on the time in front of a line marks "
    .. "that line.")
  talk:SetScript("OnMouseDown", function()
    x, y = GetCursorPosition()
    at = GetTime()
  end)
  talk:SetScript("OnMouseUp", function(_, which)
    local left, down = GetCursorPosition()
    local far = x and abs(left - x) + abs(down - y) or 0
    local quick = at and GetTime() - at < 0.4

    x = nil

    if UnitAffectingCombat("player") or not (which == "RightButton" and far < 6 and quick or which == "LeftButton" and far > 24) then
      return
    end

    local now = GetTime()

    -- a click on a name or an item means that one
    BN.After(0, function()
      if linkedAt ~= now and talk:IsVisible() then
        Open()
      end
    end)
  end)
end

-- The line between the names and the talk. Pull at it, and one of them gets what the other one loses. A click folds the names away, or brings them back. What's left of them then lights up when somebody has
-- written. (Moophisto's wish)
local function Split(view, place)
  local split = CreateFrame("Button", nil, view.frame)
  local kept = BN.Place(place)

  kept = type(kept) == "table" and kept or {}
  view.names, view.thin = BN.Clamp(tonumber(kept[1]) or view.bar and NARROW or SIDE, LEASTNAMES, 400), kept[2] and true or false
  view.split = split
  split.back = Skin.Fill(UI.Soft(split, nil, 5), "card")
  split.glow = Skin.Fill(UI.Soft(split, "BORDER", 5), "gold")
  split.glow:SetAlpha(GLOW)
  split.lines = {}

  -- a short line, so that one sees where to pull. It's golden while the mouse is there.
  for index, one in ipairs({ { "ARTWORK", "faint", 0.6 }, { "HIGHLIGHT", "gold" } }) do
    local line = split:CreateTexture(nil, one[1])

    line:SetWidth(2)
    line:SetHeight(28)
    line:SetPoint("CENTER")
    split.lines[index] = Skin.Fill(line, one[2], one[3])
  end

  split.arrow = Skin.Fill(UI.Art(split, "Chevron", 0, 0, 9, 9, "OVERLAY"), "soft")
  split.arrow:ClearAllPoints()
  split.arrow:SetPoint("CENTER")
  split.count = UI.Line(split, "GameFontHighlightSmall", -3, -4, STRIP + 6, "CENTER")

  split.lit = Skin.Fill(UI.Soft(split, "HIGHLIGHT", 5), "veil")

  UI.Tip(split, function() return view.thin and "Bring the names back" or "More room for the chat" end, function()
    return (split.new or 0) > 0 and BN.Speak("%d new from players.", split.new) or view.thin and "Click, or pull it to the right." or
      "Pull this line to the left or to the right. A click folds the names away, and one more brings them back."
  end)

  local function Let(self)
    if not self.from then
      return
    elseif not self.moved then
      view.thin = not view.thin
    elseif view.thin then
      -- pulled all the way: when they come back, they're as wide as before
      view.names = self.had > 0 and self.had or view.names
    end

    self.from = nil
    BN.SetPlace(place, { view.names, view.thin })
    view:Fit(view.wide, view.high)
    BN.Changed()
  end

  -- what a click does
  function split:Turn()
    self.from, self.moved = 0, nil
    Let(self)
  end

  split:SetScript("OnMouseDown", function(self, which)
    if which == "LeftButton" then
      self.from, self.had, self.moved = GetCursorPosition() / self:GetEffectiveScale(), view.thin and 0 or view.names, nil
      GameTooltip:Hide()
    end
  end)
  split:SetScript("OnMouseUp", Let)
  split:SetScript("OnHide", Let)
  split:SetScript("OnUpdate", function(self)
    if not self.from then
      return
    elseif not IsMouseButtonDown("LeftButton") then
      return Let(self)
    end

    local by = floor(GetCursorPosition() / self:GetEffectiveScale() - self.from + 0.5)

    if by ~= self.moved and (self.moved or abs(by) > 3) then
      self.moved = by

      local wide = self.had + by

      view.thin = wide < LEASTNAMES - 16
      view.names = view.thin and view.names or BN.Clamp(wide, LEASTNAMES, max(LEASTNAMES, view.wide - GAP - LEASTTALK))
      view:Fit(view.wide, view.high)
      BN.Changed()
    end
  end)

  -- how many lines of players are new, for as long as their names are folded away
  function split:Tell(list)
    local count, at = 0, 0

    for _, one in ipairs(list) do
      if not one.group then
        count, at = count + one.unread, one.unread > 0 and max(at, one.at or 0) or at
      end
    end

    local on, moves = Lights(view.thin and count or 0, at)

    self.new = count
    self.count:SetText(view.thin and count > 0 and (count > 99 and "99" or count) or "")
    UI.Show(self.glow, on)
    UI.Pulse(self.glow, moves, 0.08, 0.4, GLOW)
  end
end

BN.CHATLETTERS = { { -2, "Small letters", "More of the talk fits in." }, { 0, "Normal letters", "As big as in the game." }, { 2, "Big letters", "Easier to read from farther away." } }

-- How big the letters of the talks are, so many more or fewer than the game's own
function BN.ChatLetters(more)
  if more then
    BN.opt.chatletters = more
  end

  for _, view in ipairs(views) do
    -- the ones that it has had at first
    view.letters = view.letters or { view.talk:GetFont() }

    if view.letters[1] and (BN.opt.chatletters ~= 0 or BN.opt.textsize ~= 100 or view.lettered) then
      view.lettered = true
      view.talk:SetFont(view.letters[1], math.floor(view.letters[2] * BN.opt.textsize / 100 + 0.5) + BN.opt.chatletters, view.letters[3])
    end

    if view.talk.Seat then
      view.talk:Seat()
    end
  end
end

-- Thicker letters. The game has no bold kind of these, its outline is always black, and so is a shadow: around a colored name on a white ground both look dirty. So the same talk lies there again, one pixel of the screen
-- further, and each letter gets thicker in its own color and stays sharp. Names get that twice: in a third one, below the others, everything but the names has the color of the ground.
-- talk.twins: the two, and talk:Seat() puts them where they belong, which depends on how large a letter is on the screen.
local BLANK = "|T" .. BN.ART .. "Dot:%s:%s:%s:%s:64:64:0:1:0:1|t"           -- a corner of that picture, where nothing is
local LARGE, EACH = 28, 17              -- letters of so many pixels have room for a name that's thicker to the side, and one pixel more for each so many

local function Step(tall)
  return max(1, floor(tall / EACH))
end

-- a picture's room without the picture
local function Empty(what)
  local high, rest = match(what, "^[^:]*:(%d+)(.*)$")

  if not high then
    return "|T" .. what .. "|t"
  end

  local wide, x, y = match(rest, "^:(%d+):?(-?%d*):?(-?%d*)")

  return format(BLANK, high, wide or high, x and x ~= "" and x or 0, y and y ~= "" and y or 0)
end

local function Bare(text)
  return (gsub(gsub(text, "|T(.-)|t", Empty), "|H.-|h(.-)|h", "%1"))
end

-- the same line with nothing but its names, and what's left has the color that AddMessage gets
local function OnlyNames(text, ink)
  local names, you = {}, BN.Tongue("You") .. "|r"

  local function Note(color, name)
    names[#names + 1] = color .. name .. "|r"

    return "\1" .. #names .. "\1"
  end

  text = gsub(text, "(|c%x%x%x%x%x%x%x%x)|H" .. NAME .. "[^|]*|h([^|]*)|h", Note)
  text = gsub(text, "|H" .. NAME .. "[^|]*|h([^|]*)|h", function(name) return Note(ink, name) end)

  local from, to = find(text, you, 1, true)

  if from and from > 10 and find(sub(text, from - 10, from - 1), "^|c%x%x%x%x%x%x%x%x$") then
    text = sub(text, 1, from - 11) .. Note(sub(text, from - 10, from - 1), sub(text, from, to - 2)) .. sub(text, to + 1)
  end

  text = gsub(gsub(Bare(text), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")

  return (gsub(text, "\1(%d+)\1", function(index) return names[tonumber(index)] end))
end

local function Thicken(talk, back)
  if not talk._AddMessage then
    return
  end

  local twins = {}

  for index = 1, 2 do
    -- raw: it gets the colors that the talk itself has in the end
    local holder = Skin.Keep(CreateFrame("Frame", nil, back))
    local there, twin = pcall(CreateFrame, "ScrollingMessageFrame", nil, holder, "BullNecessitiesTalk")

    if not there then
      twin = CreateFrame("ScrollingMessageFrame", nil, holder)
      twin:SetFontObject(MooSize.Font("ChatFontNormal"))
      twin:SetJustifyH("LEFT")
    end

    holder:SetAllPoints()
    twin:SetFont(talk:GetFont())
    twin:SetShadowColor(0, 0, 0, 0)
    twin:SetSpacing(2)
    twin:SetFading(false)
    twin:SetMaxLines(400)
    twin:EnableMouse(false)
    twin:SetFrameLevel(back:GetFrameLevel() + 4 - index)        -- above its holder, not beside it
    twins[index] = twin
  end

  talk:SetFrameLevel(back:GetFrameLevel() + 3)
  talk.twins = twins

  local add, clear = talk._AddMessage, talk._Clear

  function talk:_AddMessage(text, red, green, blue, ...)
    local r, g, b = Skin.Tone("card")
    local ink = format("|cff%02x%02x%02x", floor((red or 1) * 255 + 0.5), floor((green or 1) * 255 + 0.5), floor((blue or 1) * 255 + 0.5))

    twins[1]:AddMessage(Bare(text), red, green, blue)
    twins[2]:AddMessage(OnlyNames(text, ink), r, g, b)

    return add(self, text, red, green, blue, ...)
  end

  function talk:_Clear()
    twins[1]:Clear()
    twins[2]:Clear()
    clear(self)
  end

  for _, what in ipairs({ "ScrollUp", "ScrollDown", "ScrollToBottom", "SetScrollOffset", "SetFont", "SetWidth", "SetHeight" }) do
    if talk[what] then
      hooksecurefunc(talk, what, function(_, ...)
        twins[1][what](twins[1], ...)
        twins[2][what](twins[2], ...)
      end)
    end
  end

  function talk:Seat()
    local _, high = self:GetFont()
    local one = Skin.Pixel(self)
    local tall = (high or 14) / one

    if self.seated ~= tall then
      local step = Step(tall)

      self.seated = tall
      twins[1]:SetPoint("TOPLEFT", self, "TOPLEFT", step * one, 0)
      -- small letters would close up with a third pixel beside them, so a name gets it below
      twins[2]:SetPoint("TOPLEFT", self, "TOPLEFT", tall >= LARGE and (step + 1) * one or 0, tall >= LARGE and 0 or -one)
    end
  end

  talk:Seat()
end

-- the same for words in one color, where a shadow can have that color. code: "|cffrrggbb", as the page writes it
local function Thick(label, code)
  local red, green, blue = match(Skin.Words(code .. "x|r"), "^|cff(%x%x)(%x%x)(%x%x)")

  if red then
    label:SetShadowColor(tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255, 1)

    local one, _, high = Skin.Pixel(label:GetParent()), label:GetFont()

    label:SetShadowOffset(Step((high or 13) / one) * one, 0)
  end
end

-- Builds all of it into a frame. w, h: how much room there is, and most: how high it can get. place: where it remembers how wide the names are. bar: the first line of the tabs is the bar of its window, with so much room
-- at the left and at the right for what's there already.
function BN.ChatView(frame, w, h, most, place, bar)
  local view = { frame = frame, words = "", tabs = {}, top = 0, lines = 0, wide = w, high = h, bar = bar, headed = false, peeks = false, shown = SIDE }

  views[#views + 1] = view
  Split(view, place)
  view.find = UI.Input(frame, 0, 0, SIDE, 40, "Search, or a new name", function(text) view.words = strtrim(text) end, function(text)
    -- Enter takes the first one that was found, and only when there's none it's somebody new
    local found = strtrim(text) ~= "" and Chat.List(strtrim(text))[1]
    local name = found and found.key or Chat.Name(text)

    if name then
      view.find:Write("")
      view.words = ""
      BN.OpenTalk(name, frame ~= (window and window.inside))
      view:Focus()
    end
  end)

  local side = UI.Box(frame, 0, 0, SIDE, 40)

  side.box = nil                        -- the talk makes room for itself, see page.long
  view.side = side
  view.list = UI.List(side, 1, -1, SIDE - 2, floor(((most or h) - 26) / ROW), ROW, function(row)
    row.name = UI.Line(row, "GameFontHighlight", 7, -4, SIDE - 34)
    row.last = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", 7, -19, SIDE - 16), "soft")
    -- something new: a quiet shape that gets brighter and darker for a moment, and how many. A narrow list has a golden line in front instead.
    row.glow = UI.Row(row, "BORDER", ROW, "high")
    row.glow:SetAlpha(GLOW)
    row.bar = Skin.Fill(row:CreateTexture(nil, "ARTWORK"), "gold")
    row.bar:SetPoint("TOPLEFT", 2, -5)
    row.bar:SetPoint("BOTTOMLEFT", 2, 5)
    row.bar:SetWidth(2)
    -- it goes along when a scroll bar makes the row narrower
    row.spot = Number(row)
    row.spot:SetPoint("TOPRIGHT", -8, -5)
    row.count = row.spot.words
  end, function(row, one)
    local seal = not one.group and BN.Badge.Is(one.key) and BN.Badge.Mark() or ""
    local name = one.group and UI.GOLD .. (Chat.IsChannel(one.key) and one.title or BN.Tongue(one.title)) .. "|r" or Hex(one.class) .. one.title .. "|r"
    local bull = not one.group and BN.opt.meet and BN.Meet.Has(one.key) and " |T" .. BN.ART .. "Icon:12|t" or ""
    local room, counted = view.shown - (one.unread > 0 and 36 or 11), one.unread > 0

    row.name:SetWidth(0)
    local words = seal .. (one.group and "" or Chat.Rank(one.key)) .. name .. bull

    BN.Verbatim(row.name, words)

    -- In a narrow list the name comes first: without the sign of the rank and the bull when it doesn't fit with them, and without the number of the new ones. The line still lights up then, and the tooltip has it.
    if view.low and row.name:GetStringWidth() > room then
      words = seal .. name
      BN.Verbatim(row.name, words)

      if counted and row.name:GetStringWidth() > room then
        room, counted = view.shown - 11, false
      end
    end

    -- who somebody is on right now, as long as he hasn't written anything new
    local as = one.unread == 0 and not one.group and BN.People.As(one.key) or ""

    local long = row.name:GetStringWidth() > room

    row.name:SetWidth(room)

    -- large letters get a little smaller, as long as that's enough
    if long then
      BN.Verbatim(row.name, words)
    end

    Thick(row.name, one.group and UI.GOLD or Hex(one.class))
    row.last:SetWidth(view.shown - 16)
    UI.Show(row.last, not view.low)
    row.name:SetPoint("TOPLEFT", 7, view.low and -3 or -4)
    row.spot:SetPoint("TOPRIGHT", -8, view.low and -3 or -5)
    BN.Verbatim(row.last, as ~= "" and UI.GREEN .. Short(as, floor(view.shown / 6)) .. "|r" or Short(Links(one.last or ""), floor(view.shown / 6.4)))

    local on, moves = Lights(one.group and 0 or one.unread, one.at)

    UI.Show(row.glow, on)
    -- the golden line is there for the number, where a narrow list has no room for that
    UI.Show(row.bar, on and not counted)
    UI.Pulse(row.glow, moves, 0.1, 0.6, GLOW)
    row.spot:Count(counted and one.unread or 0)
    -- what's said in a group isn't said to you
    Skin.Fill(row.spot.back, one.group and "high" or "gold")
    Skin.Ink(row.count, one.group and "ink" or "ongold")
  end, function(one, which)
    if which == "RightButton" then
      if not one.group then
        BN.NameMenu(frame, one.key, one.key, nil, not one.fresh and function() Forget(one.key) end or nil)
      end

      return
    end

    if one.fresh then
      Chat.Begin(one.key)
    end

    view.find:Write("")
    view.words = ""
    Pick(one.key)
  end)
  view.title = UI.Line(frame, "GameFontNormalLarge", 0, 0, 40)
  view.seal = BN.Badge.Frame(frame, 18)
  view.as = UI.Line(frame, "GameFontHighlightSmall", 0, 0, 260)
  Skin.Ink(view.as, "good")
  view.alts = UI.Button(frame, "", 0, 0, 22, function() Alts(current) end, "quiet", 20)
  UI.Art(view.alts, "Alts", 2, -1, 18, 18, "OVERLAY")
  UI.Tip(view.alts, "All characters", function()
    if not BN.People.Of(current) then
      return BN.People.Asked(current) and BN.Speak("You've asked %s.", current) or BN.Speak("Click: one talk with all characters of %s, on all characters of yours. What you write finds the one that's online.", current)
    end

    local where = BN.People.Where(current)

    return (where and BN.Speak("%s is playing as %s right now, and that's where your messages go.", BN.People.Called(current), where) or BN.Tongue("Your messages go to the character that's online.")) .. "\n\n" .. BN.Tongue(
      "Click: which ones there are, and what you call this person.") .. "\n\n" .. table.concat(BN.People.Last(current), ", ")
  end)
  view.invite = UI.Button(frame, "Invite", 0, 0, 52, function() BN.InvitePerson(current, current) end, "quiet", 20)
  UI.Tip(view.invite, "Invite", "Into your group. What becomes of it stands here in the talk, and you hear it.")
  view.invite.art = UI.Flat(view.invite, 44, 3, -2, 16, "OVERLAY")
  Skin.Fill(view.invite.art, "soft")
  view.build = UI.Button(frame, "Their build", 0, 0, 74, function() BN.LivePerson(current) end, "quiet", 20)
  UI.Tip(view.build, "Their build", "Asks what they play: Echoes, talents, gear. Players with Bull Necessities by Moophisto tell everything.")
  view.build.art = UI.Flat(view.build, 45, 3, -2, 16, "OVERLAY")
  Skin.Fill(view.build.art, "soft")
  view.mail = UI.Button(frame, "", 0, 0, 22, function() BN.MailTo(BN.People.Where(current) or current) end, "quiet", 20)
  Skin.Fill(UI.Flat(view.mail, 18, 3, -2, 16, "OVERLAY"), "soft")
  UI.Tip(view.mail, "Mail", function() return current and BN.Speak("Write a letter to %s, with gold or things in it if you like.", BN.People.Where(current) or current) or "" end)
  view.forget = UI.Button(frame, "", 0, 0, 20, function() Leave() end, "quiet", 20)
  Skin.Fill(UI.Art(view.forget, "Cross", 5, -5, 10, 10, "OVERLAY"), "soft")
  UI.Tip(view.forget, "Out of this talk", "It stays at the left. A right-click on the name there can delete it.")

  view.pitch = UI.Button(frame, "", 0, 0, 22, function() BN.Pitch.Toggle(current, view) end, "quiet", 20)
  Skin.Fill(UI.Flat(view.pitch, 58, 3, -2, 16, "OVERLAY"), "soft")
  UI.Tip(view.pitch, "A text for them", "About the addons, made for this person. A click on one of the texts puts it into your line, and you send it.")

  -- from the right to the left, with how wide each of them is with its word, and who has it at all
  view.deeds = { { view.forget, 20 }, { view.build, 74 }, { view.invite, 52 }, { view.mail, 22 }, { view.alts, 22 }, { view.pitch, 22, BN.Pitch.Allowed } }

  -- the last lines of Main, above a talk with one player. A click goes there.
  view.peek = CreateFrame("Button", nil, frame)
  Skin.Fill(UI.Soft(view.peek, nil, 6), "card", 0.6)
  Skin.Fill(UI.Soft(view.peek, "HIGHLIGHT", 6), "veil")
  view.peek.lines = {}

  for index = 1, MANY do
    view.peek.lines[index] = UI.Line(view.peek, "GameFontHighlightSmall", 8, -4 - (index - 1) * PEEK, 40)
  end

  view.peek:SetScript("OnClick", function() Pick("#main") end)
  UI.Tip(view.peek, "Main", "What's said around you while you're in this talk. A click goes there.")
  view.peek:Hide()

  local back = UI.Box(frame, 0, 0, 40, 40)
  local there, talk = pcall(CreateFrame, "ScrollingMessageFrame", nil, back, "BullNecessitiesTalk")

  -- without Chat.xml, long lines aren't indented
  if not there then
    talk = CreateFrame("ScrollingMessageFrame", nil, back)
    talk:SetFontObject(MooSize.Font("ChatFontNormal"))
    talk:SetJustifyH("LEFT")
  end

  -- the same letters as in the rest of the window, or the game's own where it hasn't got these, and some air between the lines
  local letters = MooSize.Font("ChatFontNormal")

  if type(letters) == "table" and letters:GetFont() then
    talk:SetFont(letters:GetFont())
  end

  talk:SetShadowColor(0, 0, 0, 0)
  talk:SetSpacing(2)

  view.talk, view.back = talk, back
  view.none = UI.Label(back, "GameFontHighlight", 24, -30, 40, "CENTER")
  Skin.Ink(view.none, "soft")
  talk:SetPoint("TOPLEFT", 7, -6)
  talk:SetFading(false)
  talk:SetMaxLines(400)
  Thicken(talk, back)
  talk:EnableMouse(true)
  talk:EnableMouseWheel(true)

  if talk.SetHyperlinksEnabled then
    talk:SetHyperlinksEnabled(true)
  end

  talk:SetScript("OnHyperlinkClick", function(...) BN.Safe(OnLink, ...) end)
  talk:SetScript("OnHyperlinkEnter", function(...) BN.Safe(OnPoint, ...) end)
  talk:SetScript("OnHyperlinkLeave", Unpoint)
  talk:SetScript("OnHide", Unpoint)
  hooksecurefunc(talk, "AddMessage", Stirred)
  hooksecurefunc(talk, "Clear", Stirred)
  hooksecurefunc(talk, "ScrollUp", Stirred)
  hooksecurefunc(talk, "ScrollDown", Stirred)
  talk:SetScript("OnMouseWheel", function(self, turn)
    for _ = 1, 3 do
      if turn > 0 then
        self:ScrollUp()
      else
        self:ScrollDown()
      end
    end

    UI.Show(view.down, not self:AtBottom())
  end)
  view.down = UI.Button(back, "", 0, 0, 20, function()
    talk:ScrollToBottom()
    UI.Show(view.down, false)
  end, "plain", 20)
  view.down:SetFrameLevel(talk:GetFrameLevel() + 3)
  Copying(view)
  Skin.Fill(UI.Art(view.down, "Down", 5, -5, 10, 10, "OVERLAY"), "ink")
  UI.Tip(view.down, "To the newest line")
  view.box = UI.Input(frame, 0, 0, 40, FULL, "", function(text) Typed(view, text) end, function() Send(view) end)
  view.own = UI.Button(frame, "", 0, 0, 22, function(self) UI.Menu(self, Shared(), nil, 150) end, "quiet", 22)

  function view.own.set(what)
    if what == "" then
      return
    end

    view.box:SetFocus()

    if BN.Coords.Put(what) then
      return
    elseif what == "macro" then
      BN.Macros.Pick()
    elseif what == "paste" then
      BN.PasteChat(view)
    elseif what == "name" then
      BN.Links.Put(BN.Spelling.Named("#BN"))
    elseif what == "window" then
      BN.LinkTo.box = view.box
      BN.Seek.Open("", true)
    else
      BN.Links.Put(BN.Links.Mine())
    end
  end

  UI.Moo(view.own, 3, 2, -2, 18, "OVERLAY")
  UI.Tip(view.own, "Share something", "Where you are, your build, one of your macros, or a window of this addon. It goes into the line as a short link, and whoever has this addon clicks on it.\n\nA text with several lines goes in from here, too.")

  view.faces = UI.Button(frame, "", 0, 0, 22, function(self) BN.Emojis.Pick(self, view.box) end, "quiet", 22)
  view.faces.art = UI.Art(view.faces, "Emojis", 2, -2, 18, 18, "OVERLAY")
  view.faces.art:SetTexCoord(0, 1 / 8, 0, 1 / 4)
  UI.Tip(view.faces, "Emojis", "Little taurens for :) ;) =P XD and more. A click on one writes its signs into the line. Everybody with this addon sees the tauren, all others the signs.")

  local write = view.box.Write

  -- the same for a text that nobody has typed
  function view.box:Write(text)
    write(self, text)
    Count(view)
  end

  view.box:SetScript("OnEscapePressed", function(self)
    -- like in the game: half a command doesn't stay
    if sub(self:GetText(), 1, 1) == "/" then
      self:Write("")
    end

    self:ClearFocus()
  end)
  view.box:SetHeight(22)
  -- the same list at the cursor, with a right-click on the line that you're writing
  view.spot = CreateFrame("Frame", nil, frame)
  view.spot:SetWidth(1)
  view.spot:SetHeight(1)
  view.spot.set = view.own.set
  view.box:SetScript("OnMouseUp", function(_, which)
    if which == "RightButton" then
      local x, y = GetCursorPosition()
      local scale = view.spot:GetEffectiveScale()

      view.spot:ClearAllPoints()
      view.spot:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
      UI.Menu(view.spot, Shared(true), nil, 150)
    end
  end)
  view.box:SetScript("OnReceiveDrag", function(self)
    self:SetFocus()
    BN.Macros.Dropped()
  end)
  -- the arrow keys move in the text, and up brings back what you've sent
  view.box:SetAltArrowKeyMode(false)
  view.box:SetHistoryLines(20)
  view.to = UI.Line(view.box, "GameFontHighlightSmall", 7, -6, 40)
  -- how many letters it has so far
  view.count = CreateFrame("Button", nil, view.box)
  view.count:SetPoint("TOPRIGHT", -1, -1)
  -- does he have this addon, too?
  view.mark = BN.Meet.Mark(view.box, 16)
  view.mark:SetPoint("TOPRIGHT", -4, -3)
  view.count:SetWidth(COUNT - 4)
  view.count:SetHeight(20)
  view.count:SetScript("OnClick", function() view.box:SetFocus() end)
  view.count.words = UI.Line(view.count, "GameFontHighlightSmall", 0, -5, COUNT - 9, "RIGHT")
  UI.Tip(view.count, "How long it is", "So many letters fit into one message. A longer text goes out as two messages, or as many as it takes, and no word is cut in two.\n\nLinks count with the whole code behind them.")
  view.count:Hide()
  view.goes = UI.Line(frame, "GameFontHighlightSmall", 0, 0, 40, "RIGHT")
  view.goes:SetTextColor(unpack(WARM))
  view.gone = UI.Label(frame, "GameFontHighlightSmall", 0, 0, 40)
  Skin.Ink(view.gone, "soft")
  view.box:SetScript("OnEditFocusGained", function()
    view.ring = {}

    for _, key in ipairs(Had()) do
      view.ring[#view.ring + 1] = key
    end
  end)
  view.box:SetScript("OnTabPressed", function() Next(view) end)
  view.send = UI.Button(frame, "Send", 0, 0, 58, function()
    view.box:ClearFocus()
    Send(view)
  end, "plain", 22)
  view.send.art = UI.Flat(view.send, 46, 5, -3, 16, "OVERLAY")
  Skin.Fill(view.send.art, "ink")
  UI.Tip(view.send, "Send", "Enter does the same.")

  -- everything to its place, for this much room
  function view:Fit(wide, high)
    self.wide, self.high = wide, high
    self.peekrows = high - self.top >= LOFTY and MANY or PEEKS
    self.peek:SetHeight(self.peekrows * PEEK + 7)

    local top, head = self.top, self.headed and 24 or 0
    local names = not self.thin and max(LEASTNAMES, min(self.names, wide - GAP - LEASTTALK)) or 0
    local x = names > 0 and names + GAP or STRIP + 3
    local rest = wide - x
    -- room for the line that says how many messages it takes, and for the one that says who somebody is on
    -- and for the last lines of Main
    local low, as = self.many and 14 or 0, (self.under and 13 or 0) + (self.peeks and self.peekrows * PEEK + 11 or 0)
    local tall = high - top - head - 26 - low - as

    local function At(what, left, down)
      what:ClearAllPoints()
      what:SetPoint("TOPLEFT", left, down)
    end

    -- the names, and in a low window each of them takes only one line
    UI.Show(self.find, names > 0)
    UI.Show(side, names > 0)

    if names > 0 then
      self.shown, self.low = names, names < 100 or high - top - 26 < 4 * ROW
      At(self.find, 0, -top)
      self.find:SetWidth(names)
      self.find.hint:SetWidth(0)
      self.find.hint:SetText("Search, or a new name")

      if self.find.hint:GetStringWidth() > names - 12 then
        self.find.hint:SetText("Search")
      end

      self.find.hint:SetWidth(names - 12)
      At(side, 0, -top - 24)
      side:SetWidth(names)
      side:SetHeight(high - top - 24)
      self.list:Shape(names - 2, self.low and LOWROW or ROW)

      local rows = max(1, floor((high - top - 26) / self.list.high))

      self.list:Rows(rows)
      self.list:More(rows - self.list.base)
    end

    At(self.split, names, -top)
    self.split:SetWidth(names > 0 and GAP or STRIP)
    self.split:SetHeight(high - top)
    UI.Show(self.split.back, names == 0)
    UI.Show(self.split.arrow, names == 0)
    UI.Show(self.split.lit, names == 0)

    for _, line in ipairs(self.split.lines) do
      UI.Show(line, names > 0)
    end

    -- What one can do with the player: in words when there's room for them, else as signs. What doesn't fit even so comes back in a wider window.
    local right, worded = x + rest, rest >= 330

    for _, one in ipairs(self.deeds) do
      local button, much = one[1], worded and one[2] or min(one[2], 22)
      local fits = head > 0 and right - much >= x + 70 and (not one[3] or one[3]())

      UI.Show(button, fits)

      if fits then
        button:Wide(much, 20)
        At(button, right - much, -top)
        right = right - much - 3
      end

      if button.art then
        UI.Show(button.art, not worded)
        UI.Show(button.label, worded)
      end
    end

    At(self.title, x + 2, -top - 2)
    self.title:SetWidth(max(40, right - x - 6))
    At(self.peek, x, -top - head - (self.under and 13 or 0))
    self.peek:SetWidth(rest)

    for _, line in ipairs(self.peek.lines) do
      line:SetWidth(rest - 16)
    end

    At(back, x, -top - head - as)
    back:SetWidth(rest)
    back:SetHeight(tall)
    self.none:SetWidth(max(1, rest - 48))
    talk:SetWidth(rest - 14)
    talk:SetHeight(max(1, tall - 12))
    At(self.down, rest - 24, 28 - tall)
    At(self.copy, rest - 23, -3)

    if self.sheet then
      self.sheet:Fit()
    end

    -- the line to write in, and what's behind it. In the small window the corner that one pulls at has its place next to that.
    local slim, more = rest < 300, BN.opt.emojis and 54 or 30
    local send = slim and 26 or 58
    local till = rest - send - (self.bar and 9 or 0)

    At(self.goes, x + 2, 37 - high)
    self.goes:SetWidth(max(1, till - 8))
    At(self.box, x, 22 - high)
    self.box:SetWidth(till - more)
    At(self.faces, x + till - 50, 22 - high)
    UI.Show(self.faces, BN.opt.emojis and self.box:IsShown())
    At(self.own, x + till - 26, 22 - high)
    At(self.gone, x + 2, 16 - high)
    self.gone:SetWidth(rest)
    At(self.send, x + till, 22 - high)
    self.send:Wide(send, 22)
    UI.Show(self.send.art, slim)
    UI.Show(self.send.label, not slim)
    -- the words in front of the line have to be made anew
    self.aimed = nil
  end

  -- The cursor into the line. letters: when a key has brought you here that writes something, like R, then that letter isn't meant to be in the text.
  function view:Focus(letters)
    Refresh(self)

    if not Target() then
      return
    end

    local text = self.box:GetText()

    self.box:SetFocus()

    if letters and letters ~= "" then
      BN.After(0, function()
        local now = self.box:GetText()

        if #now == #text + 1 and sub(now, 1, #text) == text and find(letters, lower(sub(now, -1)), 1, true) then
          self.box:Write(text)
        end
      end)
    end
  end

  view:Fit(w, h)
  BN.ChatLetters()

  return view
end

-- What's new

local function Other()
  return IsAddOnLoaded("WIM") and true or false
end

-- is the big window open on another page? Its door says how many are new.
local function Busy()
  return BN.OverviewShown()
end

-- Is a whisper to be seen in here right now, or in a moment? Otherwise the normal chat has to show it, whatever you've ticked.
function Chat.Shows()
  return window ~= nil and window:IsShown() or BN.PageOpen("chat") or BN.opt.chatopen and not Other() and not Busy() and not UnitAffectingCombat("player") or false
end

-- You've said something in the game's own line: that's the one that you've talked to last, and Enter goes on with them. What other addons say for you doesn't count.
local typedAt = -99

function BN.ChatTyped()
  typedAt = GetTime()
end

local function Followed(key)
  if current == "#main" or current == "#game" then
    Remember(key)
    Remember(current)
    aim = key
  elseif not (window and window:IsShown()) and not BN.PageOpen("chat") then
    Switch(key)
  end
end

Chat.OnLine(function(key, line)
  local seen = false

  if line.who == "me" and GetTime() - typedAt < 3 and key ~= current then
    Followed(key)
  end

  for _, view in ipairs(views) do
    if key == view.key and not Chat.IsGroup(key) and BN.Later.For(key)[1] then
      -- what waits for him stays below the new line
      view.filled, seen = false, seen or Look(view)
    elseif Look(view) then
      if (key == current or line.main and current == "#main") and view.key == current and view.filled then
        local day = Day(line.at)

        if day ~= view.day then
          view.day, view.clock = day, nil
          view.talk:AddMessage(UI.GREY .. day .. "|r")
        end

        Put(view.talk, current, line, view.clock)
        view.clock = Clock(line.at)
        seen = true
      end
    elseif key == view.key or line.main and view.key == "#main" then
      view.filled = false
    end
  end

  if seen then
    BN.Changed()
  end

  if line.who ~= "them" or Chat.IsGroup(key) then
    return
  end

  -- the normal chat makes a sound of its own, as long as it still gets the whispers
  if BN.opt.chatown and Chat.Shows() then
    PlaySound("TellMessage")

    if ChatEdit_SetLastTellTarget then
      ChatEdit_SetLastTellTarget(key, "WHISPER")
    end
  end

  if seen or not BN.opt.chatopen or Other() or window and window:IsShown() or Busy() then
    return
  elseif UnitAffectingCombat("player") then
    waits = waits or key
  else
    BN.Pop(key)
  end
end)

BN.On("PLAYER_REGEN_ENABLED", function()
  local key = waits

  waits = nil

  if key and BN.opt.chatopen and not (window and window:IsShown()) then
    BN.After(1, function() BN.Pop(key) end)
  end
end)

-- The small window. It's as big as you've pulled it, and when it takes the place of the game's own chat it's always there.

local WIDE, HIGH, FOLDED, BAR = 494, 244, 250, 27         -- the first two: how big it was at first until 1.6.2. Whoever has moved it, but never pulled at its corner, still has it like that.
-- Moophisto's own window: so much of the screen's height, so many times wider than high, and never wider than so much of the screen
local PART, SHAPE, WIDEST = 0.321, 2.015, 0.42
local ENOUGH, TIGHT = { 360, 140 }, { 236, 108 }         -- it doesn't get smaller than that to stand in the corner, and when there's no room above the bars either not smaller than that
local BESIDE, ABOVE, APART = 30, 16, 6  -- so much room next to the game's bars, above them, and next to a piece of MooUI
-- the first button of each bar that can stand at the lower edge: the game's own ones, and those of the big addons for bars
local BARS = { "ActionButton1", "MultiBarBottomLeftButton1", "MultiBarBottomRightButton1", "PetActionButton1", "ShapeshiftButton1", "BT4Button1", "BT4Button13", "BT4Button25", "BT4Button37", "BT4Button49",
  "BT4Button61", "ElvUI_Bar1Button1", "ElvUI_Bar2Button1", "ElvUI_Bar3Button1", "ElvUI_Bar5Button1" }
local LEAST, LOW, MOST, TALL = 250, 108, 1100, 760      -- how small and how big it can get
local ROUND, OVER = 5, 4                -- room around the inside, and above it
local CALM = 8                          -- seconds until it steps back while nobody uses it

local usedAt = 0
local standing                          -- does it take the place of the game's own chat?

-- everything inside for the size that it has
local function Arrange(wide, high)
  window.full = { wide, high }
  window.body:SetWidth(wide)
  window.body:SetHeight(high)
  window.inside:SetWidth(wide - 2 * ROUND)
  window.inside:SetHeight(high - OVER - ROUND)
  window.view:Fit(wide - 2 * ROUND, high - OVER - ROUND)
end

-- What can be in its way there, in its own units: { how far it may reach to the right, how far up, how high the thing itself is }
local function InItsWay()
  local mine, list = window:GetEffectiveScale(), {}

  -- MooUI knows where each of its pieces stands, also those that only come with a target
  if BN.MooUI.Built() then
    for _, at in ipairs(BN.MooUI.Taken(window)) do
      list[#list + 1] = { at[1] - APART, at[2] - APART, at[4] }
    end

    return list
  end

  for _, name in ipairs(BARS) do
    local button = _G[name]
    local left = button and button:IsVisible() and button:GetLeft()

    if left then
      local k = button:GetEffectiveScale() / mine

      list[#list + 1] = { left * k - BESIDE, button:GetBottom() * k - APART, button:GetTop() * k }
    end
  end

  return list
end

-- How big it is and where it stands for somebody who has never moved it: low and wide in the lower left corner, as big a part of the screen as in Moophisto's picture. Your bars stay free: it gets a
-- bit narrower or lower for them, or stands above them. Returns how wide and how high, and where its middle is, counted from the middle of the screen.
local function First()
  local k = MooSize.K(window)
  local across, up = UIParent:GetWidth(), UIParent:GetHeight()
  local high = BN.Clamp(up / k * PART, 160, TALL)
  local wide = BN.Clamp(min(high * SHAPE, across / k * WIDEST), LEAST, MOST)
  local others = InItsWay()
  local bestWide, bestHigh, low

  -- it can reach as far as it likes, or up to one of the things there. How high may it be then?
  local function Try(width, least)
    local height = high

    for _, one in ipairs(others) do
      if one[1] < width then
        height = min(height, one[2])
      end
    end

    if width >= least[1] and height >= least[2] and (not bestWide or width * height > bestWide * bestHigh) then
      bestWide, bestHigh = width, height
    end
  end

  local function Corner(least)
    Try(wide, least)

    for _, one in ipairs(others) do
      if one[1] < wide then
        Try(one[1], least)
      end
    end
  end

  Corner(ENOUGH)

  -- no room in the corner, like with the game's own bars, which begin far to the left: above them
  if not bestWide then
    local free = true

    low = 0

    for _, one in ipairs(others) do
      if one[1] < wide and one[2] < high / 2 then
        low = max(low, one[3] + ABOVE)
      end
    end

    for _, one in ipairs(others) do
      free = free and (one[1] >= wide or one[2] >= low + high or one[3] <= low)
    end

    if not free or low + high > up / k * 0.75 then
      Corner(TIGHT)
    end
  end

  wide, high, low = BN.Round(bestWide or wide), BN.Round(bestHigh or high), BN.Round(bestWide and 0 or low)

  return wide, high, wide / 2 * k - across / 2, (low + high / 2) * k - up / 2
end

-- Has nobody moved it or pulled at it yet? Then it goes to that place, also when your bars have moved.
local function Settle()
  if not window or not window.view or window.folded or window.pulled or BN.Place("chat") or BN.Place("chatsize") then
    return
  end

  local wide, high, x, y = First()
  local sign = format("%d:%d:%d:%d", wide, high, x, y)

  if sign ~= window.settled then
    window.settled = sign
    window:SetWidth(wide)
    window:SetHeight(high)
    Arrange(wide, high)
    UI.Place(window, "chat", x, y)
    BN.Changed()
  end
end

-- it's moved, so from now on it also stays as big as it is
local function Moved()
  if window.full and BN.Place("chat") and not BN.Place("chatsize") then
    BN.SetPlace("chatsize", { window.full[1], window.full[2] })
  end
end

-- back to that place, for somebody who has moved it
local function Corner()
  for _, name in ipairs({ "chat", "chatsize", "chatside" }) do
    BN.SetPlace(name, nil)
  end

  window.settled = nil
  window.view.names, window.view.thin = NARROW, false
  Settle()
end

-- what the small bull at the upper left corner of the small window offers
local function Looks()
  local list = { { "names", window.view.thin and "Bring the names back" or "Fold the names away", "The players at the left. The line next to them does the same, and one can pull at it." } }

  for _, one in ipairs(BN.CHATLETTERS) do
    list[#list + 1] = one
  end

  list[#list + 1] = { "corner", "Into the corner", "Low and wide in the lower left corner of the screen, with a narrow list of names, like Moophisto has it. Your bars stay free." }
  list[#list + 1] = { "all", "All choices", "What's in Moo Chat, what opens by itself, and how you get out of a talk. In the big window." }

  return list
end

local function Pulled()
  if not window.pulled then
    return
  end

  window.pulled = false
  window:StopMovingOrSizing()

  local wide, high = BN.Round(window:GetWidth()), BN.Round(window:GetHeight())

  BN.SetPlace("chatsize", { wide, high })
  UI.Keep(window, "chat")

  Arrange(wide, high)
  BN.Changed()
end

-- Escape closes it, but not while it's the only chat
local function Escapes(on)
  for index = #UISpecialFrames, 1, -1 do
    if UISpecialFrames[index] == "BullNecessitiesChat" then
      table.remove(UISpecialFrames, index)
    end
  end

  if on then
    tinsert(UISpecialFrames, "BullNecessitiesChat")
  end
end

local function Build()
  local size = BN.Place("chatsize")
  local wide = BN.Clamp(type(size) == "table" and tonumber(size[1]) or WIDE, LEAST, MOST)
  local high = BN.Clamp(type(size) == "table" and tonumber(size[2]) or HIGH, LOW, TALL)
  local x, y

  window = CreateFrame("Frame", "BullNecessitiesChat", UIParent)
  window:SetWidth(wide)
  window:SetHeight(high)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  window.ground = UI.Fill(window, 0.085, 0.065, 0.115, 0.96)
  window.edge = UI.Edge(window, 0.75)
  -- above the game's own chat. Its corner makes room for more of it, and with Shift it makes all of it bigger, like at the other windows.
  UI.Sizable(window, "chat", false, nil, Moved)

  if not size and not BN.Place("chat") then
    wide, high, x, y = First()
    window:SetWidth(wide)
    window:SetHeight(high)
    window.settled = format("%d:%d:%d:%d", wide, high, x, y)
  end

  UI.Place(window, "chat", x or -262, y or -32)
  UI.Drag(window, "chat", Moved)
  window:SetResizable(true)
  window:SetMinResize(LEAST, LOW)
  window:SetMaxResize(MOST, TALL)
  Escapes(not BN.ChatOnly())

  local body = UI.Body(window)

  -- All in one line: the bull, the tabs and the buttons, so that the talk has the room (Moophisto's wish). Folded up it says how many are new.
  UI.Moo(window, 12, 5, -4, 19)
  window.words = UI.Line(window, "GameFontNormal", 30, -8, 160)
  window.looks = CreateFrame("Button", nil, body)
  window.looks:SetPoint("TOPLEFT", 4, -3)
  window.looks:SetWidth(21)
  window.looks:SetHeight(21)
  window.looks:RegisterForDrag("LeftButton")
  window.looks:SetScript("OnDragStart", function() window:GetScript("OnDragStart")(window) end)
  window.looks:SetScript("OnDragStop", function() window:GetScript("OnDragStop")(window) end)
  window.looks:SetScript("OnClick", function(self) UI.Menu(self, Looks(), BN.opt.chatletters, 150) end)

  Skin.Fill(UI.Soft(window.looks, "HIGHLIGHT", 5), "veil", 0.18)
  UI.Tip(window.looks, "Moo Chat", "Click: smaller or bigger letters, the names at the left, and all choices.\n\nTake the window by this line to move it, and pull at its lower right corner for another size.")

  function window.looks.set(what)
    if what == "names" then
      window.view.split:Turn()
    elseif what == "corner" then
      Corner()
    elseif what == "all" then
      window:Hide()
      BN.OpenPage("chat")
      BN.ChatChoices(true)
    else
      BN.ChatLetters(what)
    end
  end

  window.wide = UI.Button(body, "", 0, 0, 20, function()
    window:Hide()
    BN.OpenPage("chat")
  end, "quiet", 20)
  UI.Corner(window.wide, -51, -4)
  Skin.Fill(UI.Flat(window.wide, 43, 4, -4, 12, "OVERLAY"), "ink")
  UI.Tip(window.wide, "Big window", "The same with more room, and with everything that one can choose.")

  local close = UI.Button(window, "", 0, 0, 20, function(_, which)
    if BN.ChatOnly() then
      window:Fold(true)
      return
    end

    window:Hide()

    if which == "RightButton" then
      BN.opt.chatopen = false
      BN.Say("Moo Chat doesn't open by itself any more. /bull chat opens it, and its page has the tick.")
    end
  end, "quiet", 20)

  close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Corner(close, -5, -4)
  UI.Tip(close, "Close", function()
    return BN.ChatOnly() and "It's your only chat right now, so its bar stays." or
      "What was said stays. /bull chat opens it again. For ten minutes the next whisper only brings the bar at the top.\n\nRight-click: it doesn't open by itself any more."
  end)
  Skin.Fill(UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"), "ink")
  UI.Fold(window, FOLDED, BAR, -28, -4, 20)

  local inside = CreateFrame("Frame", nil, body)

  inside:SetPoint("TOPLEFT", ROUND, -OVER)
  window.inside = inside
  window.view = BN.ChatView(inside, wide - 2 * ROUND, high - OVER - ROUND, TALL, "chatside", { 23, 70 })

  window.emotes = BN.EmoteBar(body, window, 0)

  local grip = UI.Grip(body, 13)

  MooSize.windows[window].words = "Pull here for more room. With Shift, or with the mouse wheel, everything gets bigger or smaller, the words, too. Right-click: their normal size."
  MooSize.Corner(window, body, grip)

  local pull, let = grip:GetScript("OnMouseDown"), grip:GetScript("OnMouseUp")

  grip:SetScript("OnMouseDown", function(self, which)
    if IsShiftKeyDown() then
      pull(self, which)
    elseif which == "LeftButton" then
      window.pulled = true
      window:StartSizing("BOTTOMRIGHT")
    end
  end)
  grip:SetScript("OnMouseUp", function(self, which)
    let(self, which)
    Pulled()
  end)
  window:SetScript("OnSizeChanged", function(_, now, tall)
    if window.pulled then
      Arrange(now, tall)
      BN.Changed()                      -- the tabs may need another line now
    end
  end)
  Arrange(wide, high)
  window:SetScript("OnShow", function()
    usedAt = GetTime()
    Settle()
    BN.Changed()
  end)
  window:SetScript("OnHide", function()
    Pulled()
    closedAt = GetTime()
    BN.Changed()
  end)
end

-- Somebody has whispered: the window comes by itself. In a dungeon or a raid, and when you've just closed it, only its bar comes, which says how many are new.
function BN.Pop(key)
  local small = IsInInstance() or GetTime() - closedAt < QUIET

  if small then
    if not window then
      Build()
    end

    window:Show()
    window:Fold(true)
    BN.Changed()
  else
    BN.OpenTalk(key)
  end
end

-- opens the talk with somebody. page: in the big window when that's where you are
function BN.OpenTalk(key, page)
  if key and not Chat.IsGroup(key) then
    key = BN.People.Key(key)
    Chat.Begin(key)
  end

  Switch(key or current)

  if page and BN.PageOpen("chat") then
    BN.Changed()
    return
  elseif not window then
    Build()
  end

  window:Show()
  window:Fold(false)
  BN.Changed()
end

-- /bull chat
function BN.ToggleChat(name)
  name = name and Chat.Name(name)

  if name then
    BN.OpenTalk(name)
    window.view:Focus()
  elseif window and window:IsShown() and not window.folded then
    if BN.ChatOnly() then
      window:Fold(true)
    else
      window:Hide()
    end
  else
    BN.OpenTalk()
  end
end

-- Is it the only chat? Then the game's own one is hidden, see ChatGame.lua.
function BN.ChatOnly()
  return BN.Does("chat") and BN.opt.chatgroups and BN.opt.chatonly and true or false
end

-- the small window itself, as long as it's there
function BN.ChatWindow()
  return window and window:IsShown() and not window.folded and window or nil
end

-- the line that one writes in, for the game's own line, which comes to the same place when there's no other chat
function BN.ChatLine()
  return window and window.view
end

-- As the only chat it's always there, except for when its page is open.
local function Stand()
  local only = BN.ChatOnly()

  if only ~= standing then
    standing = only

    if only and not window then
      Build()
    end

    if window then
      Escapes(not only)
    end
  end

  if only and not window:IsShown() and not BN.PageOpen("chat") then
    window:Show()
  end
end

-- While nobody uses it, the only chat steps back: the words stay, and one sees the game through the rest of it.
local function Calm()
  if not window or not window:IsShown() then
    return
  end

  local view = window.view
  local writing = view.box:HasFocus() or view.find:HasFocus()
  local strata = standing and not writing and "LOW" or "HIGH"

  -- the only chat lies below your bags and the other windows of the game, like that one did, but not while you write
  if window.strata ~= strata then
    window.strata = strata
    window:SetFrameStrata(strata)
  end

  -- the small button over the words is only there while the mouse is
  if not MouseIsOver(view.copy) then
    view.copy:SetAlpha(MouseIsOver(window) and 0.5 or 0)
  end

  if not standing or window.folded or window.pulled or writing or MouseIsOver(window) or window.emotes:IsVisible() and MouseIsOver(window.emotes) then
    usedAt = GetTime()
  end

  local calm = GetTime() - usedAt > CALM
  -- Dark words need more behind them than bright ones: the game is dark in most places.
  local thin = not calm and 1 or Skin.Mode() == "light" and 0.7 or 0.45

  if thin == (window.thin or 1) then
    return
  end

  window.calm, window.thin = calm, thin
  window.ground:SetAlpha(thin)
  view.back.back:SetAlpha(thin)

  for _, line in ipairs(window.edge) do
    line:SetAlpha(calm and 0.3 or 1)
  end

  for _, part in ipairs({ view.side, view.find, view.split, view.box, view.send, view.title, view.peek, view.invite, view.build, view.forget, view.mail, view.alts, view.own, view.faces, window.wide, window.looks, window.emotes }) do
    part:SetAlpha(calm and 0.45 or 1)
  end

  for _, tab in ipairs(view.tabs) do
    tab:SetAlpha(calm and 0.6 or 1)
  end
end

BN.Start(function()
  BN.Every(0.1, Pointing)
  BN.Every(0.2, function()
    Stand()
    Calm()
  end)

  -- some addons put the bars into their places a moment after the login
  for _, seconds in ipairs({ 2, 6, 15 }) do
    BN.After(seconds, Settle)
  end
  BN.Every(1, function()
    Quiet()

    -- what has just come stops to move after a while
    for _, view in ipairs(views) do
      if view.lit and time() - view.lit > LIT then
        view.lit = nil
        BN.Changed()
      end
    end
  end)
  Chat.OnLine(function(key)
    touched = key == current and GetTime() or touched

    for _, view in ipairs(views) do
      view.lit = time()
    end
  end)
end)

BN.View(function()
  for _, view in ipairs(views) do
    Refresh(view)
  end

  -- after that, because what you're reading isn't new any more
  local count, herd = Chat.Unread(), BN.opt.chatgroups and Chat.New("#herd") or 0

  if window and window:IsShown() then
    window.words:SetText("Moo Chat" .. (count > 0 and UI.EMBER .. format("  %d new|r", count) or "") .. (herd > 0 and UI.GOLD .. format("  The Herd: %d|r", herd) or ""))
    UI.Show(window.words, window.folded or not BN.opt.chatgroups)
  end
end)

-- a click on an item with Shift puts it into the line that you're writing
if ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(text)
    local box = text and not BN.JustMoved() and BN.ChatFocus()

    if box then
      box:Insert(BN.Links.Plain(text))

      -- the game thinks that nobody has taken the link, and asks how many of the stack you want
      BN.After(0, function()
        if _G.StackSplitFrame and _G.StackSplitFrame:IsShown() then
          _G.StackSplitFrame:Hide()
        end
      end)
    end
  end)
end

-- The page

local page = { name = "chat", title = "Moo Chat", plain = "whispers, groups", moo = 12, hat = "HatChat", tip =
  "Whispers like in a messenger: one talk per player, with everything that was said before. Guild, group and world chat, too, and it can take the place of the game's own chat." }
local ticks = {}
local TICKS = { chat = { "Moo Chat is on", "Without the tick nothing is written down, and no window opens." },
  chatopen = { "Open by itself when somebody whispers", "The small window. In a fight it waits until that's over." },
  chatown = { "Take whispers out of the normal chat", "They're only here then. In a fight, and while this window doesn't open by itself, they're in the normal chat, too, so that you never miss one." },
  chatgroups = { "Tabs for all other chats, too", "What's said around you, guild, group, raid, world chat, Trade and other channels, and what the game says. That's only kept until you log out." },
  chatenter = { "Enter writes in here", "The key that you write with opens Moo Chat, in the tab that you were in last. R answers whoever has whispered last. Commands that begin with a / work in here, too." },
  chatonly = { "Hide the game's own chat", "Then Moo Chat is the only one. It stays open, and while you don't use it, one sees the game through it. The combat log is hidden, too. You can pull at its lower right corner to "
    .. "change its size." } }

-- how many are new, for the door
page.badge = Chat.Unread

local ROOM, CHOICES = 26, 158             -- below the talk: the line with the two buttons, and all that one can choose
local EDGE, COLUMN = 2, 220             -- and there: where the first column begins, and how far the next one is

-- What one can choose is folded away most of the time, so that the talk has the room (all of the outside reviewers have asked for that). on: true or false, nil turns it around.
function BN.ChatChoices(on)
  if on == nil then
    on = not BN.opt.chatchoices
  end

  BN.opt.chatchoices = on and true or false
  BN.Changed()
end

function page.build(frame)
  local outer, high = frame, BN.HIGH - ROOM - CHOICES

  page.view = BN.ChatView(frame, BN.WIDE, BN.HIGH - ROOM, BN.HIGH - ROOM, "chatsidebig")
  page.more = UI.Button(frame, "", 0, -BN.HIGH + ROOM - 5, 130, function() BN.ChatChoices() end, "quiet", 20)
  UI.Tip(page.more, "Chat options", "When Moo Chat opens by itself, what's in it, which chats have a tab, and how you get out of a talk.")
  page.small = UI.Button(frame, "Small window", BN.WIDE - 110, -BN.HIGH + ROOM - 5, 110, function()
    BN.CloseWindow()
    BN.OpenTalk()
  end, "quiet", 20)
  UI.Tip(page.small, "Small window", "The same in a window of its own, that you can have open while you play.")

  -- all below here belongs to the choices
  frame = CreateFrame("Frame", nil, outer)
  frame:SetPoint("TOPLEFT")
  frame:SetWidth(BN.WIDE)
  frame:SetHeight(BN.HIGH)
  page.choices = frame
  high = high + ROOM

  local column, row, tick = 0, 0, nil

  -- three columns under a heading each
  local function Head(words)
    column, row = column + 1, 0

    local head = UI.Line(frame, "GameFontHighlight", EDGE + (column - 1) * COLUMN, -high - 12, COLUMN - 12)

    head:SetText(words)
    page.heads[column] = head
  end

  -- where the next line of that column begins
  local function Next()
    row = row + 1

    return EDGE + (column - 1) * COLUMN, -high - 14 - row * 20
  end

  local function Tick(key, words, tip, run, title)
    local x, y = Next()

    tick = UI.Tick(frame, words, x, y, COLUMN - 12, run or function(on) BN.opt[key] = on end)
    UI.Tip(tick, title or words, tip)
    ticks[#ticks + 1] = { tick, key }
  end

  -- a word and its list. The word gets so much of the width.
  local function Drop(words, wide, options, get, set)
    local x, y = Next()
    local label = UI.Line(frame, "GameFontHighlightSmall", x, y - 4, wide - 6)

    label:SetText(words)

    return UI.Drop(frame, x + wide, y, COLUMN - 12 - wide, options, get, set, 18), label
  end

  -- those that change how the whole chat works
  local function Main(key)
    local one = TICKS[key]

    Tick(key, one[1], one[2], function(on)
      BN.opt[key] = on

      -- the only chat has to have everything
      if key == "chatonly" and on then
        BN.opt.chat, BN.opt.chatgroups = true, true
      end

      BN.ChatKeys()
    end)
  end

  -- what Main shows has changed
  local function Again()
    for _, view in ipairs(views) do
      view.filled = view.filled and view.key ~= "#main"
    end

    BN.Changed()
  end

  page.view.list.still = true
  page.heads = {}
  page.emotes = BN.EmoteBar(outer, function() return BN.WindowOf("chat") end, -50)

  Head("Windows")
  Main("chat")
  Main("chatopen")
  Main("chatonly")
  Tick("chatflash", "Flash when something is new", "The Herd and names with something new light up until you've read it. Without the tick there's only the number.")
  page.letters, page.size = Drop("Letters of the talks", 98, BN.CHATLETTERS, function() return BN.opt.chatletters end, function(value) BN.ChatLetters(value) end)
  -- whoever sits in a talk for hours doesn't see any more what's said around him
  page.back, page.when = Drop("Out of a talk", 84, { { "stay", "I stay in it", "You go back to Main yourself." }, { "sent", "Back to Main after sending",
    "As soon as you've sent something. Main shows everything, and what you type there still goes to the same player." }, { 5, "Back after 5 quiet minutes", "When nobody has said anything in the talk for so long. Never while you write." }, { 15, "Back after 15 quiet minutes", "When nobody has said anything in the talk for so long. Never while you write." } },
    function() return BN.opt.chatback == "time" and BN.opt.chatquiet or BN.opt.chatback end, function(value)
    BN.opt.chatback = type(value) == "number" and "time" or value
    BN.opt.chatquiet = type(value) == "number" and value or BN.opt.chatquiet
    touched = GetTime()
    BN.Changed()
  end)

  Head("What shows where")
  Main("chatgroups")
  Main("chatown")
  Tick("chatworld", "World in Main", "The world chat shows up in the tab Main, too, between everything else. Without the tick it's only in its own tab.", function(on)
    Chat.WorldInMain(on)
    Again()
  end)
  Tick("chatgame", "Game in Main", "Loot, experience, and the lines of the server and of addons, Moophisto's too, show up in the tab Main as well. Without the tick they're only in the tab Game. What you ask for with a command, rolls and "
    .. "achievements are in Main all the same.", function(on)
    Chat.GameInMain(on)
    Again()
  end)
  Tick("chatpeek", "Last lines of Main above a talk", "While you're in a talk with one player, you still see above it what's said around you: the last three lines of your guild, your group, the world chat and nearby, and six in a high window. A click on them goes to Main.")
  Tick("chatherd", "The Herd", "A chat channel for everybody on this server who has Bull Necessities by Moophisto, and nobody else. You join it automatically, and it has a tab of its own. Without the tick, or after /leave, you stay out of it.",
    function(on) BN.HerdChat.Want(on) end)

  Head("While you write")
  Main("chatenter")
  Tick("typos", "Fix my typos while I write", "In the line of Moo Chat, in English. Names, links, commands and the talk of the game stay as they are. Backspace right after it brings your own word back.")
  Tick("emojis", "Little taurens for :) ;) =P and XD", "Only on your screen: what goes out are the signs that were typed. The button with the face next to the line has all of them.", function(on) BN.Emojis.Switch("emojis", on) end)
  Tick("emojisgame", "Taurens in the game's chat, too", "For what's said from now on.", function(on) BN.Emojis.Switch("emojisgame", on) end)
  Tick("emotes", "Emote bar", "A small bar at the right side of Moo Chat with your favorite emotes: a click does one, and the arrow next to it picks another one.")
  page.offline, page.away = Drop("When somebody isn't online", 124, { { "ask", "Ask me", "It asks whether your message should go out as soon as the player is back, or another one." }, { "keep",
    "Send it when they're back", "Your message waits, and goes out by itself as soon as the player is online." }, { "never", "Do nothing", "Like in the game: the message is lost." } }, function() return
    BN.opt.offline end, function(value) BN.opt.offline = value end)
end

-- A longer window has more of the talk in it, and what lies below that moves down.
function page.long(extra)
  page.extra = extra

  for _, piece in ipairs({ page.more, page.small }) do
    local point, _, _, x, y = piece:GetPoint(1)

    piece.usual = piece.usual or y
    piece:ClearAllPoints()
    piece:SetPoint(point, x, piece.usual - extra)
  end

  page.choices:ClearAllPoints()
  page.choices:SetPoint("TOPLEFT", 0, -extra)
  page.unfolded = nil                   -- the talk gets its room with the next look

  return true
end

-- draws all lines again, because they look different now
function BN.RefillChat()
  for _, view in ipairs(views) do
    view.filled = nil
  end

  BN.Changed()
end

function page.show(key)
  -- the small window shows the same, so it goes. That doesn't count as closing it.
  if window and window:IsShown() then
    local before = closedAt

    window:Hide()
    closedAt = before
  end

  if type(key) == "string" and key ~= "" then
    if not Chat.IsGroup(key) then
      Chat.Begin(key)
    end

    Switch(key)
  end
end

function page.refresh()
  local only = BN.ChatOnly()

  local open = BN.opt.chatchoices and true or false

  if page.unfolded ~= open then
    page.unfolded = open
    UI.Show(page.choices, open)
    page.more:Words(open and "Hide options" or "Chat options")

    local high = BN.HIGH - ROOM + (page.extra or 0) - (open and CHOICES or 0)
    local y = -high - 5

    -- the two buttons are right below the talk
    for _, piece in ipairs({ page.more, page.small }) do
      local point, _, _, x = piece:GetPoint(1)

      piece:ClearAllPoints()
      piece:SetPoint(point, x, y)
    end

    page.view:Fit(BN.WIDE, high)
  end

  page.offline:Refresh()
  page.back:Refresh()
  page.letters:Refresh()

  for _, one in ipairs(ticks) do
    one[1]:Set(BN.opt[one[2]] and (one[2] ~= "chatonly" or only))

    -- another addon opens a window already
    if one[2] == "chatopen" then
      one[1]:Usable(not Other() and not only)
      one[1].label:SetText(Other() and "WIM opens a window already, so this one doesn't" or TICKS.chatopen[1])
    elseif one[2] == "chatown" then
      one[1]:Usable(not only)
    end
  end

  BN.HeadLine(not BN.Does("chat") and "It's off" or current and Chat.IsGroup(current) and "Kept until you log out" or "Kept for 30 days")
end

-- what a walkthrough can point at
page.parts = function()
  local view, marks = page.view, {}

  for index, one in ipairs(ticks) do
    marks[index] = one[1]
  end

  local herd

  for _, tab in ipairs(view and view.tabs or {}) do
    herd = herd or tab.key == "#herd" and tab:IsShown() and tab or nil
  end

  return view and { tabs = view.tabs, herd = herd, side = view.thin and view.split or { view.find, view.side }, split = view.split, talk = view.back, alts = view.alts:IsShown() and view.alts or nil, write = { view.box, view.send }, emotes = page.emotes, ticks = marks, small = page.small, share = view.own, peek = view.peek:IsShown() and view.peek or nil } or {}
end

BN.Page(page)

-- Writing, without the mouse

-- the cursor goes into the line, wherever that's open
local function Write(letters)
  if BN.PageOpen("chat") then
    page.view:Focus(letters)
  else
    BN.OpenTalk()
    window.view:Focus(letters)
  end
end

-- The key that one writes with: into the talk that you were in last. letters: what that key would write itself, see ChatGame.lua.
function BN.WriteChat(letters)
  if not current then
    Switch(Before() or Last())
  elseif not Target() then
    Switch(Last())
  end

  -- there's nobody to write to in here, so the game's own line has to do
  if not current or not Target() then
    ChatFrame_OpenChat("")
    return
  end

  Write(letters)

  if not BN.db.toldEnter then
    BN.db.toldEnter = true
    BN.Say("%s writes in Moo Chat now, in the tab that you were in last. Commands that begin with a / work there, too. The page Moo Chat has a tick to switch that off, and one to hide the game's own chat.",
      BN.EnterKey() or "Enter")
  end
end

-- the key for commands: the same line, with a / in it
function BN.SlashChat()
  if not Target() then
    Switch(not current and Before() or Last())
  end

  if not Target() then
    ChatFrame_OpenChat("/")
    return
  end

  Write()

  local box = (BN.PageOpen("chat") and page or window).view.box
  local begun = box:GetText()

  -- the arrow up brings back what you had begun to write
  if begun ~= "" and sub(begun, 1, 1) ~= "/" then
    box:AddHistoryLine(begun)
  end

  -- whatever the key has written itself gives way, and the game does it like that, too
  box:Write("/")
  BN.After(0, function() box:Write("/") end)
end

-- a whisper to somebody. text: what's in the line already
function BN.WriteTo(name, text, letters)
  name = BN.People.Key(name)
  Chat.Begin(name)
  Switch(name)

  if text and text ~= "" then
    for _, view in ipairs(views) do
      view.box:Write(text)
    end

    drafts[name] = text
  end

  Write(letters)

  -- the first time after a login the window has only just been made, and its line is still empty
  for _, view in ipairs(text and text ~= "" and views or {}) do
    if view.box:GetText() == "" then
      view.box:Write(text)
    end
  end
end

-- Is there a Herd that one can ask? Not when you've left it, or without Moo Chat.
function BN.CanAskHerd()
  return BN.HerdChat.Wanted()
end

-- To The Herd, with a link to the window that you need help with already in the line. You write the question, and nothing goes out by itself. name: of its page, or nil
function BN.AskHerd(name)
  if not BN.CanAskHerd() then
    return BN.Say("The Herd is off. Moo Chat has a tick for it, under Choices.")
  end

  local words = name and BN.LinkTo.Here(name)
  local link = words and BN.LinkTo.Text(words) .. " "

  Switch("#herd")

  if not BN.PageOpen("chat") then
    BN.OpenTalk()
  end

  -- what you've begun to write there stays
  for _, view in ipairs(views) do
    local text = view.box:GetText()

    if link and not find(text, link, 1, true) then
      view.box:Write(strtrim(text) == "" and link or text .. " " .. link)
    end

    drafts["#herd"] = view.box:GetText()
  end

  BN.Changed()
  Write()
end

-- the key that answers: opens it with the one who has written last
function BN.AnswerChat(letters)
  local name = Newest()

  if name then
    BN.WriteTo(name, nil, letters)
  else
    BN.WriteChat(letters)
  end
end

-- Puts something into the line that you're writing, or into the one that you'd write in with Enter. Says whether there was one.
function BN.ChatInsert(text)
  local line

  for _, view in ipairs(views) do
    line = line or view.box:HasFocus() and view.box
  end

  if not line then
    if not Target() then
      Switch(not current and Before() or Last())
    end

    if not Target() then
      return false
    end

    Write()
    line = (BN.PageOpen("chat") and page or window).view.box
  end

  line:Insert(text)

  return true
end
