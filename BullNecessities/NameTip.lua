-- The mouse on a player's name in Moo Chat: how far that player is in Endless Harvest, in Endless Growth, and in Endless Vitality, the one that gives Stamina (Moophisto's wish, January 1, 2027).
--
-- The server only tells everybody his own ranks. So they come from the addon on the other side: with your mouse on the name for a moment it gets asked, with a whisper that nobody sees. The question is for a
-- shared build with a number that nobody has, like in Meet.lua, so a version from before this answers "none". Until there's an answer, and for whoever isn't online, there's the skill tree of his setup, if he
-- has ever given you one (Setups.lua), and how old that is.

local _, BN = ...

local floor, max = math.floor, math.max
local format, lower, match = string.format, string.lower, string.match

local NameTip = { ASKS = 990098 }

BN.NameTip = NameTip

local PREFIX, QUESTION = "BULLN", "get;" .. NameTip.ASKS
local NODES = { { 30112, "Endless Harvest" }, { 2002, "Endless Growth" }, { 2000, "Endless Vitality", "Stamina" } }   -- in the order of the answer, "lvl;119;40;35". The third word says what it gives.
local LOOK, PAUSE = 0.4, 1.5            -- seconds with your mouse on a name until he's asked, and between two questions
local WAIT = 8                          -- seconds for the answer
local FRESH, AGAIN, OLD = 300, 120, 1800 -- so long is an answer good for, and then he's asked again: after that, after no answer, and after one from an older version
local DATED = 600                       -- seconds from which on the tooltip says how old it is

local known = {}                        -- small name -> { levels, told = time() of that, next = not asked before that, asked = the question is still on its way, old = his version doesn't tell }
local trees = {}                        -- name -> { code, levels }: what was in the setup that he has given
local over                              -- whose tooltip is on the screen: { name, head, owner, title, at = since when, words }
local askedAt = -99

local function One(name)
  local key = lower(name)

  known[key] = known[key] or { next = -99 }

  return known[key]
end

-- your own, or nil as long as the server hasn't said
function NameTip.Mine()
  local ranks = BN.Tree.Applied()
  local levels = {}

  for index, node in ipairs(NODES) do
    levels[index] = ranks and (tonumber(ranks[node[1]]) or 0) or nil
  end

  return ranks and levels or nil
end

-- what this addon says to one that asks
function NameTip.Answer()
  local levels = NameTip.Mine()

  return levels and format("lvl;%d;%d;%d", levels[1], levels[2], levels[3]) or "lvl;"
end

-- from the setup that he has given: the levels, and when that was
local function Given(name)
  local code, at = BN.Setups.Told(name)
  local one = trees[lower(name)]

  if not code then
    return nil
  elseif not one or one.code ~= code then
    local setup = BN.Setups.Read(code)
    local path = setup and setup.path and BN.Tree.Read(setup.path)
    local top = {}

    for _, step in ipairs(path and path.steps or {}) do
      top[step[1]] = max(top[step[1]] or 0, step[2])
    end

    one = { code = code, levels = path and {} or nil }
    trees[lower(name)] = one

    for index, node in ipairs(path and NODES or {}) do
      one.levels[index] = top[node[1]] or 0
    end
  end

  return one.levels, at
end

-- The newest that's known of this player: { harvest, growth, vitality }, and when he has said it, or nil
function NameTip.Of(name)
  if lower(name) == lower(BN.name) then
    return NameTip.Mine(), time()
  end

  local one, levels, at = known[lower(name)], Given(name)

  if one and one.levels and (not levels or one.told >= (at or 0)) then
    return one.levels, one.told
  end

  return levels, at
end

local function Ago(at)
  local seconds = max(0, time() - (at or 0))

  return seconds < 3600 and BN.Speak("%d min ago", max(1, floor(seconds / 60))) or seconds < 86400 and BN.Speak("%d h ago", floor(seconds / 3600)) or BN.Speak("%d days ago", floor(seconds / 86400))
end

-- why there are no levels
local function Why(name)
  local one, has = known[lower(name)], BN.Meet.Has(name)

  if lower(name) == lower(BN.name) then
    return "not known yet"
  elseif one and one.asked then
    return "asking..."
  elseif one and one.old then
    return "This player's version of Bull Necessities is too old to tell the levels."
  elseif has == false then
    return "The levels aren't known: this player doesn't use Bull Necessities."
  end

  return "The levels aren't known. They come from players who are online and have Bull Necessities, too."
end

-- What's below the name: { { left, right }, ... }, and all of it as one text, to see whether it has changed
local function Lines(name)
  local levels, at = NameTip.Of(name)
  local list, all = {}, {}

  if levels then
    for index, node in ipairs(NODES) do
      local title = GetSpellInfo((select(3, BN.Tree.Node(node[1], 1))) or 0) or node[2]

      list[index] = { title .. (node[3] and " (" .. BN.Tongue(node[3]) .. ")" or ""), tostring(levels[index]) }
    end

    if time() - (at or 0) >= DATED then
      list[#list + 1] = { BN.Speak("Levels from %s", Ago(at)) }
    end
  else
    list[1] = { BN.Tongue(Why(name)) }
  end

  for index, line in ipairs(list) do
    all[index] = line[1] .. (line[2] or "")
  end

  return list, table.concat(all, "\n")
end

local function Write(tooltip)
  local list, words = Lines(over.name)

  over.head(tooltip)

  for _, line in ipairs(list) do
    if line[2] then
      tooltip:AddDoubleLine(line[1], line[2], 0.85, 0.8, 0.86, 1, 0.82, 0.4)
    else
      tooltip:AddLine(line[1], 0.62, 0.57, 0.66, 1)
    end
  end

  over.words = words
end

-- Fills a tooltip that has its place already and is still empty. head(tooltip): what stands above the levels, and its first line is the title. Without it that's the name.
function NameTip.Fill(tooltip, name, head)
  -- somebody whose talk goes on with all characters: the one that he's playing
  name = BN.People.Where(name) or name
  over = { name = name, at = GetTime(), head = head or function(tip) tip:SetText(name, 1, 0.82, 0.4) end }
  Write(tooltip)
  over.owner, over.title = tooltip:GetOwner(), _G.GameTooltipTextLeft1:GetText()
end

local function Ask(name)
  local one, now = One(name), GetTime()

  one.asked, one.next, askedAt = true, now + AGAIN, now
  BN.Share.Whisper(name, QUESTION)
  BN.After(WAIT, function() one.asked = nil end)
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, who)
  local one = prefix == PREFIX and way == "WHISPER" and type(text) == "string" and who and known[lower(who)]

  -- only what was asked for
  if not one or not one.asked then
    return
  end

  local harvest, growth, vitality = match(text, "^lvl;(%d%d?%d?%d?);(%d%d?%d?%d?);(%d%d?%d?%d?)$")

  if harvest then
    one.levels, one.told, one.next = { tonumber(harvest), tonumber(growth), tonumber(vitality) }, time(), GetTime() + FRESH
    one.asked, one.old = nil, nil
  elseif text == "lvl;" then
    one.asked, one.old = nil, nil       -- the server hasn't told him yet
  elseif text == "none;" .. NameTip.ASKS then
    one.asked, one.old, one.next = nil, true, GetTime() + OLD
  end
end)

-- he comes back with another version, maybe
BN.Channel.OnLeft(function(name)
  local one = known[lower(name)]

  if one then
    one.asked, one.old, one.next = nil, nil, one.old and -99 or one.next
  end
end)

-- While the mouse stays there: he's asked, and the answer comes into the tooltip that's open
local function Watch()
  if not over then
    return
  elseif not GameTooltip:IsShown() or GameTooltip:GetOwner() ~= over.owner or _G.GameTooltipTextLeft1:GetText() ~= over.title then
    over = nil
    return
  end

  local now, name = GetTime(), over.name

  if BN.opt.meet and lower(name) ~= lower(BN.name) and now - over.at >= LOOK and now - askedAt >= PAUSE then
    local one = One(name)

    if not one.asked and now >= one.next then
      -- whether he has the addon at all is a question of its own, and whoever doesn't isn't asked again and again
      if BN.Meet.Has(name, true) then
        Ask(name)
      end
    end
  end

  local _, words = Lines(name)

  if words ~= over.words then
    GameTooltip:ClearLines()
    Write(GameTooltip)
    GameTooltip:Show()
  end
end

BN.Start(function()
  BN.Every(0.2, Watch)
end)
