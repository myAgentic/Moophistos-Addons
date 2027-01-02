-- Players who have this addon, too. When your mouse is over somebody the game's tooltip says whether he has it, and which version, and when you whisper somebody you see it, whether that's in Moo Chat or in the game's own line.
--
-- Who that is comes from the greetings in the hidden channel (Herd.lua), so it can take a minute after the login until somebody shows up. For a whisper that isn't enough: there his addon gets asked, with a
-- whisper that nobody sees. The question is for a shared build with a number that nobody has, and every version since the first one answers that with "none". No answer means that he doesn't have it.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Meet = {}

BN.Meet = Meet

local find, lower, match, min = string.find, string.lower, string.match, math.min

local SIGN = "|T" .. BN.ART .. "Icon:14|t "
Meet.ASKS = 990099

local PREFIX, QUESTION = "BULLN", "get;" .. Meet.ASKS
local OURS = { BULLN = true, BNMooPeople = true, BNMooLater = true, BNCowsino = true, BNCowTable = true }   -- whoever says something with one of these has it
local ANSWER = 6                        -- seconds for the answer
local LABEL = "Bull Necessities by Moophisto"
local TELLS = "1.5.5"                   -- since then the answer says which version it is
local LOOK, PAUSE = 0.4, 1.5            -- seconds with your mouse on somebody until he's asked, and between two questions like that
local KEEP, AGAIN, MOST = 1800, 180, 3600 -- so long is a yes good for, and a no. Every further no counts twice as long as the one before, up to an hour.

local known = {}                        -- small name -> { at, version, has = true, false or nil when he isn't there, asks = the answer is still on its way, long = for how long that's good }

local function One(name)
  known[lower(name)] = known[lower(name)] or { at = -9999 }

  return known[lower(name)]
end

-- what has come out of a question: true, false, or nil when he isn't online
local function Know(one, has)
  local news = one.has ~= has

  one.long = has and KEEP or min((one.long and not one.has and one.long or AGAIN / 2) * 2, MOST)
  one.had = has or has == nil and (one.has or one.had) or nil
  one.at, one.asks, one.has = GetTime(), nil, has

  if news then
    BN.Changed()
  end
end

local function Ask(name)
  local one = One(name)

  one.at, one.asks = GetTime(), true
  BN.Share.Whisper(name, QUESTION)
  BN.After(ANSWER, function()
    if one.asks then
      Know(one, false)
    end
  end)
end

-- Does this player have it? Its version or true, false when he doesn't, and nil when nobody knows, because the question is still on its way or because he isn't there. ask: finds out when it isn't known.
function Meet.Has(name, ask)
  local herd = _G.MooHerd
  local has = name and name ~= "" and herd and herd.Uses and herd:Uses("B", name)

  if type(has) == "string" or not name or name == "" then
    return has or nil
  end

  local one = One(name)

  if one.version and (has or one.has) then
    return one.version
  end

  if ask and BN.opt.meet and not one.asks and GetTime() - one.at > (one.long or AGAIN) and name ~= BN.name then
    Ask(name)
  end

  return has or one.has
end

-- Has he, or had he when he was here last? Only what's known already: nobody gets asked, and nothing is written down.
function Meet.Knows(name)
  local herd, one = _G.MooHerd, known[lower(name)]

  return herd and herd.Uses and herd:Uses("B", name) and true or one ~= nil and (one.has or one.had) == true
end

-- Why nobody knows it: "asks" while the answer is on its way, "gone" when the server has said that he isn't there, or nil
function Meet.Why(name)
  local one = known[lower(name)]

  return one and (one.asks and "asks" or one.has == nil and one.at > 0 and "gone") or nil
end

-- He's there again, he has just said something. Without this he wouldn't be asked for up to an hour after the server has said that he isn't there.
function Meet.Back(name)
  local one = known[lower(name)]

  if one and one.has == nil and not one.asks then
    one.at, one.long = -9999, nil
  end
end

-- which version others hear of from here
function Meet.Mine()
  local herd = _G.MooHerd
  local mine = herd and herd.addons and herd.addons.B

  return mine and (mine.public or mine.version) or ""
end

local function Number(version)
  local major, minor, patch = match(version or "", "^(%d+)%.?(%d*)%.?(%d*)")

  return (tonumber(major) or 0) * 10000 + (tonumber(minor) or 0) * 100 + (tonumber(patch) or 0)
end

-- is this version from before that one?
function Meet.Before(version, other)
  return Number(version) < Number(other)
end

-- is there a newer one than this?
local function Old(version)
  local herd = _G.MooHerd
  local news = herd and herd.News and herd:News("B")

  return Number(version) < math.max(Number(news), Number(Meet.Mine()))
end

-- What the tooltip says behind the name of the addon, and its color
local function Answer(name)
  local has, one = Meet.Has(name), known[lower(name)]

  if type(has) == "string" then
    if Old(has) then
      return BN.Speak("%s, an old version", has), 1, 0.6, 0.35
    end

    return has, 1, 0.82, 0.4
  elseif has and one and one.has then
    return BN.Speak("yes, older than %s", TELLS), 1, 0.6, 0.35
  elseif has then
    return BN.Tongue("yes"), 1, 0.82, 0.4
  elseif has == false then
    return BN.Tongue("no"), 0.62, 0.57, 0.66
  end

  return BN.Tongue(one and one.asks and "asking..." or "not known yet"), 0.62, 0.57, 0.66
end

-- the same in words, or nil
function Meet.Words(name, has)
  if has then
    return BN.Speak("%s uses Bull Necessities by Moophisto", name) .. (type(has) == "string" and " " .. has or "")
  elseif has == false then
    return BN.Speak("%s doesn't use Bull Necessities by Moophisto", name)
  end
end

-- A small Moophisto that shows it: in color for a yes, gray and crossed out for a no, and nothing as long as nobody knows. mark:Put(name)
function Meet.Mark(parent, size)
  local mark = CreateFrame("Frame", nil, parent)

  mark:SetWidth(size)
  mark:SetHeight(size)
  mark:EnableMouse(true)
  mark.art = BN.UI.Art(mark, "Icon", 0, 0, size, size, "ARTWORK")
  mark.cross = BN.UI.Art(mark, "Cross", size * 0.42, -size * 0.42, size * 0.58, size * 0.58, "OVERLAY")
  mark.cross:SetVertexColor(0.95, 0.42, 0.3)
  BN.UI.Tip(mark, function() return Meet.Words(mark.name, mark.has) end, function()
    return mark.has and "Builds, tables in the Cowsino and one talk with all characters work with this player." or "No answer from their side. The addon is free, and EbonForge installs it with one click."
  end)

  function mark:Put(name)
    local has = nil

    if name and BN.opt.meet then
      has = Meet.Has(name, true)
    end

    self.name, self.has = name, has
    BN.UI.Show(self, has ~= nil)
    BN.UI.Show(self.cross, has == false)
    self.art:SetDesaturated(has == false)
    self.art:SetAlpha(has and 1 or 0.6)
  end

  mark:Hide()

  return mark
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, who)
  if OURS[prefix] and way == "WHISPER" and who and who ~= "" then
    local one = One(who)
    local news = not one.has
    local version = prefix == PREFIX and match(text or "", "^ver;(%d+[%d%.]*)$")

    one.version = version and #version <= 8 and version or one.version

    Know(one, true)

    if news then
      BN.People.Met(who)
    end
  end
end)

-- He has logged out, or can't be reached. When he's back he can have another version, so what's known about that is over, too.
BN.Channel.OnLeft(function(name)
  local one = known[lower(name)]

  if one then
    one.version = nil

    -- he isn't asked again right away, because the game says each time that he isn't there
    if one.asks or one.has ~= nil then
      Know(one, nil)
    end
  end
end)

-- a line of his: he's there, so it's worth asking him again if he wasn't, or didn't have it
BN.On("CHAT_MSG_WHISPER", function(_, name)
  local one = name and known[lower(name)]

  if one and not one.has and not one.asks and GetTime() - one.at > 20 then
    known[lower(name)] = nil
  end
end)

local over                              -- whose tooltip is on the screen: { name, line = the number of our line in it, at = since when, words, tries }
local askedAt = -99

local function Add(tooltip)
  local words, r, g, b = Answer(over.name)

  tooltip:AddDoubleLine(SIGN .. LABEL, words, 1, 0.82, 0.4, r, g, b)
  over.line, over.words = tooltip:NumLines(), words

  if BN.Badge.Is(over.name) and not over.seal then
    over.seal = true
    tooltip:AddLine("|T" .. BN.Badge.ART .. ":14|t " .. BN.Tongue("This is Moophisto"), 1, 0.83, 0.45)
  end
end

local function OnUnit(tooltip)
  local _, unit = tooltip:GetUnit()

  over = nil

  if BN.ready and BN.opt.meet and unit and UnitIsPlayer(unit) then
    over = { name = UnitName(unit), at = GetTime(), tries = 0 }
    Add(tooltip)
  end
end

GameTooltip:HookScript("OnTooltipSetUnit", function(self) BN.Safe(OnUnit, self) end)

-- one of the lines of the game's tooltip
local function Piece(side, index)
  return _G["GameTooltipText" .. side .. index]
end

-- Where our line is right now. Another addon for tooltips may have moved it, or thrown it out.
local function Find()
  for index = GameTooltip:NumLines(), 1, -1 do
    local left = Piece("Left", index)

    if left and find(left:GetText() or "", LABEL, 1, true) then
      return index
    end
  end
end

-- While your mouse stays on him: he's asked, and the answer comes into the line that's there already
local function Watch()
  if not over then
    return
  end

  local _, unit = GameTooltip:GetUnit()

  if not GameTooltip:IsShown() or not unit or UnitName(unit) ~= over.name then
    over = nil
    return
  end

  local now, has = GetTime(), Meet.Has(over.name)

  if type(has) ~= "string" and now - over.at >= LOOK and now - askedAt >= PAUSE then
    local before = One(over.name).asks

    Meet.Has(over.name, true)
    askedAt = One(over.name).asks and not before and now or askedAt
  end

  local line = Find()

  if not line and over.tries < 3 then
    over.tries = over.tries + 1
    Add(GameTooltip)
    GameTooltip:Show()
  elseif line then
    local words, r, g, b = Answer(over.name)
    local right = Piece("Right", line)

    if right and words ~= over.words then
      over.words = words
      right:SetText(words)
      right:SetTextColor(r, g, b)
      -- so that the tooltip is as wide as it has to be
      GameTooltip:Show()
    end
  end
end

-- The game's own line: the small Moophisto stands at its right end while it's a whisper

local marks = {}                        -- a line to write in -> its mark

local function Line(box)
  local who = box:GetAttribute("chatType") == "WHISPER" and box:GetAttribute("tellTarget")

  if not BN.ready or not who and not marks[box] then
    return
  elseif not marks[box] then
    marks[box] = Meet.Mark(box, 16)
    marks[box]:SetPoint("RIGHT", -10, 0)
  end

  marks[box]:Put(who and match(who, "^[^%-]+") or nil)
end

BN.Start(function()
  BN.Every(0.2, Watch)

  if type(_G.ChatEdit_UpdateHeader) == "function" then
    hooksecurefunc("ChatEdit_UpdateHeader", function(box)
      BN.Safe(Line, box)
    end)
  end

  BN.View(function()
    for box, mark in pairs(marks) do
      if box:IsShown() then
        mark:Put(mark.name)
      end
    end
  end)
end)
