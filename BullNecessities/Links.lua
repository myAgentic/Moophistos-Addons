-- Builds as links in the chat. "[Build: Hoofington, Fire Mage #K7F3QM]" is only words for the game, so it can be said in every chat, and everybody can read it. Whoever has this addon sees a link instead, and a
-- click on it brings the whole build: his addon asks the one who has said it, and when that one is gone, everybody else in the hidden channel who has it. The six letters at the end are made out of the build, so
-- nobody can put another one in its place. They're also a short code: in the box for pasting a build they alone are enough, as long as somebody who has it is online.
--
-- Macros travel the same way, as "[Macro: Charge #K7F3QM]", see Macros.lua.
--
-- Behind the hidden prefix:  getl;<letters>    partl;<letters>;<number>;<of so many>;<piece>    nonel;<letters>    busyl;<letters>    hasl;<letters>
-- In the hidden channel:     lnk;<letters>;?   who has it?        lnkd;<letters>;?   somebody has answered

local _, BN = ...

local Channel, Seal = BN.Channel, BN.Seal
local byte, concat, find, floor, format, gsub, lower, match, max, random, sub, upper = string.byte, table.concat, string.find, math.floor, string.format, string.gsub, string.lower, string.match, math.max, math.random,
  string.sub, string.upper

local PREFIX = "BNBuildLink"
local ABC = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"         -- without those that look alike
local LONG = 6                          -- letters of the short code
local LETTERS = string.rep("[%u%d]", LONG)
local PATTERN = "%[Build: ([^%[%]#]-) #(" .. LETTERS .. ")%]"
local MACRO = "%[Macro: ([^%[%]#]-) #(" .. LETTERS .. ")%]"
local PIECE, MOST = 200, 24             -- letters of a build in one line, and so many lines at most
local PACE, FULL = 0.25, 160            -- seconds between two lines, and with so many waiting others are asked instead
local WAIT, ASKS = 12, 8                -- seconds until the next piece has to be there, and for the others to say that they have it
local KEPT, OLD = 80, 60 * 86400        -- builds that are kept for others, and for how long
local AGAIN = 20                        -- seconds until the same player gets the same one once more
local COLOR, GOLDEN = "|cff7fc8ff", "|cffffc45c"
local EVENTS = { "SAY", "YELL", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "WHISPER", "WHISPER_INFORM", "CHANNEL", "EMOTE" }

local Links = {}

BN.Links = Links

local waits = {}                        -- letters -> { from, til, parts, runs, step = 1 for the one who has said it and 2 for everybody else, title }
local outbox = {}                       -- { name, text }
local gave = {}                         -- name:letters -> when
local answers = {}                      -- letters -> when to say that we have it, and to whom

local function Store()
  return BN.Under(BN.db, "links")
end

-- the six letters of a build
function Links.Sign(code)
  local hash, text = Seal.Hash("link " .. code), ""

  for index = 1, LONG do
    local place = byte(hash, index) % #ABC + 1

    text = text .. sub(ABC, place, place)
  end

  return text
end

-- keeps one, so that others can have it from here
function Links.Keep(code, sign)
  sign = sign or Links.Sign(code)
  Store()[sign] = { time(), code }

  local list = {}

  for one, kept in pairs(Store()) do
    if type(kept) ~= "table" or type(kept[2]) ~= "string" or time() - (tonumber(kept[1]) or 0) > OLD then
      Store()[one] = nil
    else
      list[#list + 1] = { one, tonumber(kept[1]) or 0 }
    end
  end

  table.sort(list, function(a, b) return a[2] > b[2] end)

  for index = KEPT + 1, #list do
    Store()[list[index][1]] = nil
  end

  return sign
end

-- is there one of them in this text?
local function Has(text)
  return type(text) == "string" and (find(text, "[Build: ", 1, true) or find(text, "[Macro: ", 1, true) or BN.LinkTo.Has(text) or BN.Coords.Has(text)) and true or false
end

-- What's in such a code: the build, and the setup that it's from, if it is one. nil when it isn't anything.
function Links.Read(code)
  local setup = sub(code or "", 1, 5) == "SET1~" and BN.Setups.Read(code)

  if setup then
    return setup.build, setup
  end

  local build = code and sub(code, 1, 5) ~= "SET1~" and BN.ReadBuild(code)

  return build and BN.Mend(build) or nil
end

-- the code for this one, when it's here already: from a link, or from somebody's setup
local function Here(sign)
  local kept = Store()[sign]

  return type(kept) == "table" and type(kept[2]) == "string" and kept[2] or nil
end

-- "Fire Mage": the talent tree with the most points, and the class
local function What(build)
  local class, tree = BN.CLASSES[build.class] or "?", BN.Talents.Main(build)

  return tree and tree ~= "" and tree .. " " .. class or class
end

Links.What = What

-- The words for the chat, and the build is kept for whoever clicks on it. setup: when it's everything that somebody has. by: whose it is.
function Links.Text(build, setup, by)
  local sign = Links.Keep(setup and setup.code or BN.BuildCode(build))
  local name = gsub(by or setup and setup.by or build.by or build.name or BN.name, "[%[%]#|]", "")

  if name == "" then
    name = BN.name
  end

  -- its own name says more than the class alone, but both have to fit
  return format("[Build: %s, %s #%s]", #name > 40 and match(sub(name, 1, 40), "^(.*) ") or sub(name, 1, 40), What(build), sign)
end

-- your own one, as it is right now
function Links.Mine()
  local code = BN.Setups.Answer()
  local setup = code and BN.Setups.Read(code)

  return setup and Links.Text(setup.build, setup, BN.name) or nil
end

-- Puts it into the line that you're writing, in Moo Chat or in the game's own one
function Links.Put(text)
  if not text then
    BN.Say("There's nothing to show yet: this character has no Echoes.")
    return
  end

  local box = BN.ChatFocus() or ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()

  if box then
    box:Insert(text .. " ")
  elseif BN.Does("chat") and BN.opt.chatenter and BN.WriteChat then
    BN.WriteChat()
    box = BN.ChatFocus()

    if box then
      box:Insert(text .. " ")
    end
  elseif ChatFrame_OpenChat then
    ChatFrame_OpenChat(text .. " ")
  end
end

-- the words in a line of the chat become something that one can click on. who: whoever has said it
function Links.Dress(text, who)
  if not Has(text) then
    return text
  end

  who = gsub(who or "", "[:|]", "")
  -- windows of this addon, see LinkTo.lua
  text = BN.LinkTo.Has(text) and BN.LinkTo.Dress(text) or text
  -- places, see Coords.lua
  text = BN.Coords.Has(text) and BN.Coords.Dress(text, who) or text
  text = gsub(text, PATTERN, function(title, sign) return format("%s|Hbnbuild:%s:%s|h[Build: %s]|h|r", COLOR, who, sign, title) end)

  return (gsub(text, MACRO, function(title, sign) return format("%s|Hbnmacro:%s:%s|h[Macro: %s]|h|r", GOLDEN, who, sign, title) end))
end

-- And back into words. The server doesn't know this kind of link, so it may never go out as one.
function Links.Plain(text)
  text = BN.Emojis.Plain(BN.Coords.Plain(BN.LinkTo.Plain(text)))

  for _, kind in ipairs({ "bnbuild", "bnmacro" }) do
    if type(text) == "string" and find(text, "|H" .. kind .. ":", 1, true) then
      text = gsub(text, "|c%x%x%x%x%x%x%x%x|H" .. kind .. ":[^:|]*:(%w+)|h%[(.-)%]|h|r", "[%2 #%1]")
      text = gsub(text, "|H" .. kind .. ":[^:|]*:(%w+)|h%[(.-)%]|h", "[%2 #%1]")
    end
  end

  return text
end

-- the letters of a short code, or of such a line, or nil
function Links.Find(text)
  text = strtrim(text or "")

  return match(text, "#(" .. LETTERS .. ")%]") or match(upper(text), "^#?(" .. LETTERS .. ")$")
end

local function Whisper(name, text)
  outbox[#outbox + 1] = { name, text }
end

local function Done(sign, code)
  local one = waits[sign]

  if one then
    waits[sign] = nil

    for _, run in ipairs(one.runs) do
      BN.Safe(run, code)
    end

    BN.Changed()
  end
end

local function Everybody(sign)
  local one = waits[sign]

  one.step, one.til, one.from, one.parts = 2, GetTime() + ASKS, nil, {}
  BN.Channel.Want()
  BN.Channel.Say(format("lnk;%s;?", sign))
end

-- Brings a build: run(code), or run(nil) when nobody has it any more. from: who has said it
function Links.Get(sign, from, run)
  local code = Here(sign)

  if code then
    return run(code)
  elseif waits[sign] then
    table.insert(waits[sign].runs, run)
    return
  end

  waits[sign] = { from = from, til = GetTime() + WAIT, parts = {}, runs = { run }, step = 1 }

  if from and from ~= "" and lower(from) ~= lower(BN.name) then
    Whisper(from, "getl;" .. sign)
  else
    Everybody(sign)
  end
end

-- a click on one: it opens in By the Tomes
function Links.Open(sign, from, title)
  local waiting = true

  Links.Get(sign, from, function(code)
    local build, setup = Links.Read(code)

    waiting = false

    if build then
      BN.ShowBuild(BN.Copy(build), "link" .. sign, setup and { boss = setup.boss, mobs = setup.mobs, bar = setup.bar } or nil)
    else
      BN.Say("Nobody who has this build is online right now. Try it again later.")
    end
  end)

  if waiting then
    BN.Say("Getting the build%s...", title and " " .. title or "")
  end
end

local function Give(name, sign)
  local code, key = Here(sign), name .. ":" .. sign

  if gave[key] and GetTime() - gave[key] < AGAIN then
    return
  elseif not code then
    return Whisper(name, "nonel;" .. sign)
  elseif #outbox >= FULL then
    -- half the server clicks on it: those who have it already can give it, too
    table.insert(outbox, 1, { name, "busyl;" .. sign })
    return
  end

  local count = floor((#code - 1) / PIECE) + 1

  gave[key] = GetTime()

  if count > MOST then
    return Whisper(name, "nonel;" .. sign)
  end

  for index = 1, count do
    Whisper(name, format("partl;%s;%d;%d;%s", sign, index, count, sub(code, (index - 1) * PIECE + 1, index * PIECE)))
  end
end

local function Piece(sender, sign, index, count, text)
  local one = waits[sign]

  index, count = tonumber(index), tonumber(count)

  -- only from the one who was asked
  if not one or not one.from or lower(one.from) ~= lower(sender) or not index or not count or count > MOST or index < 1 or index > count then
    return
  end

  one.parts[index], one.til = text, GetTime() + WAIT

  for part = 1, count do
    if not one.parts[part] then
      return
    end
  end

  local code = concat(one.parts, "", 1, count)

  -- is it what the letters say?
  if Links.Sign(code) == sign and (BN.Macros.Read(code) or Links.Read(code)) then
    Links.Keep(code, sign)
    Done(sign, code)
  elseif one.step == 1 then
    Everybody(sign)
  else
    Done(sign, nil)
  end
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix ~= PREFIX or way ~= "WHISPER" or not BN.ready or type(sender) ~= "string" or sender == "" or sender == BN.name then
    return
  end

  local word, sign, rest = match(text or "", "^(%a+);(" .. LETTERS .. ");?(.*)$")
  local one = sign and waits[sign]

  if word == "getl" then
    Give(sender, sign)
  elseif word == "partl" then
    Piece(sender, sign, match(rest, "^(%d+);(%d+);(.*)$"))
  elseif (word == "nonel" or word == "busyl") and one and one.step == 1 and one.from and lower(one.from) == lower(sender) then
    Everybody(sign)
  elseif word == "hasl" and one and one.step == 2 and not one.from then
    -- the first one who has it
    one.from, one.til = sender, GetTime() + WAIT
    Whisper(sender, "getl;" .. sign)
    BN.Channel.Say(format("lnkd;%s;?", sign))
  end
end)

Channel.On("lnk", function(rest, sender)
  local sign = match(rest, "^(" .. LETTERS .. ");")

  if sign and Here(sign) then
    answers[sign] = { GetTime() + 0.3 + random() * 3, sender }
  end
end)

Channel.On("lnkd", function(rest)
  local sign = match(rest, "^(" .. LETTERS .. ");")

  answers[sign or ""] = nil
end)

-- Clicks in the game's own chat. It doesn't know this kind of link, and only this one goes to us.
if type(ItemRefTooltip) == "table" and ItemRefTooltip.SetHyperlink then
  local show = ItemRefTooltip.SetHyperlink

  ItemRefTooltip.SetHyperlink = function(self, link, ...)
    local kind, from, sign = match(link or "", "^bn(%a+):([^:]*):(" .. LETTERS .. ")")

    if sign and (kind == "build" or kind == "macro") then
      HideUIPanel(self)

      return BN.Safe(kind == "build" and Links.Open or BN.Macros.Open, sign, from)
    elseif match(link or "", "^bnmoo:") then
      HideUIPanel(self)

      return BN.Safe(BN.LinkTo.Open, sub(link, 7))
    elseif match(link or "", "^bnmap:") then
      HideUIPanel(self)

      return BN.Safe(BN.Coords.Open, sub(link, 7))
    elseif match(link or "", "^bnface:") then
      HideUIPanel(self)                 -- a little tauren has nothing to open

      return
    end

    return show(self, link, ...)
  end
end

BN.Start(function()
  for _, event in ipairs(EVENTS) do
    ChatFrame_AddMessageEventFilter("CHAT_MSG_" .. event, function(_, _, text, sender, ...)
      if Has(text) then
        return false, Links.Dress(text, event == "WHISPER_INFORM" and BN.name or sender), sender, ...
      end
    end)
  end

  -- "No player named ... is currently playing" after one of these lines isn't for the chat
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = Channel.NotThere(text)

    return name ~= nil and Channel.Hides(name, Links.wrote and Links.wrote[lower(name)], 15)
  end)
  BN.On("CHAT_MSG_SYSTEM", function(text)
    local name = Channel.NotThere(text)

    for sign, one in pairs(name and waits or {}) do
      if one.from and lower(one.from) == lower(name) then
        if one.step == 1 then
          Everybody(sign)
        else
          Done(sign, nil)
        end

        break
      end
    end
  end)

  Links.wrote = {}

  -- a click with Shift on such a link puts it into the game's line as it is, and there it becomes words again
  for index = 1, NUM_CHAT_WINDOWS or 1 do
    local line = _G["ChatFrame" .. index .. "EditBox"]

    if type(line) == "table" and line.HookScript then
      line:HookScript("OnTextChanged", function(self)
        local text = self:GetText() or ""
        local plain = BN.Spelling.Named(Links.Plain(text))

        if plain ~= text then
          self:SetText(plain)
        end
      end)
    end
  end

  BN.Every(PACE, function()
    local line = table.remove(outbox, 1)

    if line then
      Links.wrote[lower(line[1])] = GetTime()
      SendAddonMessage(PREFIX, line[2], "WHISPER", line[1])
    end

    local now = GetTime()

    for sign, one in pairs(answers) do
      if now >= one[1] then
        answers[sign] = nil
        Whisper(one[2], "hasl;" .. sign)
        break
      end
    end

    for sign, one in pairs(waits) do
      if now > one.til then
        if one.step == 1 then
          Everybody(sign)
        else
          Done(sign, nil)
        end

        break
      end
    end
  end)
end)
