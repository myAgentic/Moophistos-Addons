-- The mouse on a player's name in Moo Chat: how far that player is in Endless Harvest, in Endless Growth, and in Endless Vitality, the one that gives Stamina (Moophisto's wish, January 1, 2027).
--
-- The server only tells everybody his own ranks. So they come from the addon on the other side: with your mouse on the name for a moment it gets asked, with a whisper that nobody sees. The question is for a
-- shared build with a number that nobody has, like in Meet.lua, so a version from before this answers "none". Until there's an answer, and for whoever isn't online, there's the skill tree of his setup, if he
-- has ever given you one (Setups.lua), and how old that is.
--
-- The mouse on the picture of his prestige says which rank that is, and how many prestiges, as soon as his addon has told that along with the levels.

--
-- The list of /who has the prestige, too (Moophisto's wish, January 2, 2027), see NameTip.Prestige. For players without this addon it comes from the mark that Ebonhold's server puts at everything that somebody
-- writes in a chat. That one only says the rank, so there it's "8+". Whoever hasn't written anything stays without one.

local _, BN = ...

local floor, max = math.floor, math.max
local format, lower, match = string.format, string.lower, string.match

local NameTip = { ASKS = 990098 }

BN.NameTip = NameTip

local PREFIX, QUESTION = "BULLN", "get;" .. NameTip.ASKS
local NODES = { { 30112, "Endless Harvest" }, { 2002, "Endless Growth" }, { 2000, "Endless Vitality", "Stamina" } }   -- in the order of the answer, "lvl;119;40;35". The third word says what it gives.
local LOOK, PAUSE = 0.4, 1.5            -- seconds with your mouse on a name until he's asked, and between two questions
local WAIT, LATE = 12, 60               -- seconds for the answer, and so long one still counts that comes later
local FRESH, SOON, OLD = 300, 30, 1800  -- so long is an answer good for, and then he's asked again: after that, after none or an empty one, and after one from an older version
local SINCE = "1.6.5"                   -- the first version that tells the levels
local FETCH = 5                         -- seconds that your own ranks may take to come from the server when somebody asks, see Tree.Fetch
local DATED = 600                       -- seconds from which on the tooltip says how old it is

local COUNTS = "1.8"                    -- the first version that tells the prestiges
local AGAIN, LINE = 600, 40             -- seconds until somebody from a list is asked again, and so many wait at most
local KEEP, MOST = 60 * 86400, 4000     -- seconds and players that the marks from the chat are kept

local known = {}                        -- small name -> { levels, told = time() of that, next = not asked before that, asked = the question is still on its way, at = when that was, old = his version doesn't tell,
                                        -- empty = his game hasn't read his tree, silent = no answer, prestiges = how many, or nil }
local trees = {}                        -- name -> { code, levels }: what was in the setup that he has given
local over                              -- whose tooltip is on the screen: { name, head, lines = what makes its lines, owner, title, at = since when, words }
local askedAt = -99
local line = {}                         -- names from a list that get asked one after the other, the one that was on the screen last comes first
local told = {}                         -- small name -> { at, prestiges, when }: what his setup says, so that a list doesn't search all of them each time it's drawn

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

-- What this addon says to one that asks. When your ranks aren't here yet, they're fetched first. The prestiges are a line of their own, because older versions only take three numbers.
function NameTip.Tell(name, left)
  local levels, prestiges = NameTip.Mine(), BN.Mint.Done()

  left = left or FETCH

  if not levels and left > 0 then
    BN.Tree.Fetch()
    BN.After(0.5, function() NameTip.Tell(name, left - 0.5) end)

    return
  end

  BN.Share.Whisper(name, levels and format("lvl;%d;%d;%d", levels[1], levels[2], levels[3]) or "lvl;")

  if prestiges > 0 then
    BN.Share.Whisper(name, format("prs;%d", prestiges))
  end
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

    one = { code = code, levels = path and {} or nil, prestiges = setup and setup.prestige }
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
    return BN.Tongue("not known yet")
  elseif not BN.opt.meet then
    return BN.Speak("The levels aren't known, because you've switched this off in the settings: %s", BN.Tongue("Tooltips and whispers say who has this addon, too"))
  elseif one and one.asked or BN.Meet.Why(name) == "asks" then
    return BN.Tongue("asking...")
  elseif one and one.empty then
    return BN.Tongue("This player's game hasn't loaded the skill tree yet. The levels come as soon as the player opens it once.")
  elseif type(has) == "string" and BN.Meet.Before(has, SINCE) then
    return BN.Speak("This player has Bull Necessities %s. That's too old to tell the levels, it takes %s or newer.", has, SINCE)
  elseif one and one.old then
    return BN.Tongue("This player's version of Bull Necessities is too old to tell the levels.")
  elseif has == false then
    return BN.Tongue("The levels aren't known: this player doesn't use Bull Necessities.")
  elseif has and one and one.silent then
    return BN.Tongue("This player has Bull Necessities, but there was no answer. I'll ask again in a moment.")
  elseif BN.Meet.Why(name) == "gone" then
    return BN.Tongue("The levels aren't known: this player isn't online.")
  end

  return BN.Tongue("The levels aren't known. They come from players who are online and have Bull Necessities, too.")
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
    list[1] = { Why(name) }
  end

  for index, line in ipairs(list) do
    all[index] = line[1] .. (line[2] or "")
  end

  return list, table.concat(all, "\n")
end

-- How many prestiges the rank of his picture stands for. What he has said himself only counts when it goes with that rank.
local function Count(name, rank)
  local ranks, one = BN.Part("PrestigeData", "Milestones"), known[lower(name)]
  local first, after = nil, nil
  local exact = lower(name) == lower(BN.name) and BN.Mint.Done() or one and one.prestiges or 0

  if type(ranks) == "table" then
    first, after = ranks[rank] and tonumber(ranks[rank].totalPrestiges), ranks[rank + 1] and tonumber(ranks[rank + 1].totalPrestiges)
  end

  if exact > 0 and exact >= (first or 1) and (not after or exact < after) then
    return BN.Tongue(BN.Plural(exact, "prestige", "prestiges"))
  elseif not first then
    return nil
  elseif not after then
    return BN.Speak("%d prestiges or more", first)
  elseif after - 1 == first then
    return BN.Tongue(BN.Plural(first, "prestige", "prestiges"))
  end

  return BN.Speak("%d to %d prestiges", first, after - 1)
end

local function RankLines(name)
  local count = Count(name, over.rank)

  return count and { { count } } or {}, count or ""
end

local function Write(tooltip)
  local list, words = over.lines(over.name)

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
  over = { name = name, at = GetTime(), lines = Lines, head = head or function(tip) tip:SetText(name, 1, 0.82, 0.4) end }
  Write(tooltip)
  over.owner, over.title = tooltip:GetOwner(), _G.GameTooltipTextLeft1:GetText()

  if lower(name) == lower(BN.name) then
    BN.Tree.Fetch()
  end
end

-- the same for the picture of his prestige: which rank it is
function NameTip.Rank(tooltip, name, rank)
  over = { name = name, rank = rank, at = GetTime(), lines = RankLines, head = function(tip) tip:SetText(BN.Speak("Prestige rank %d", rank), 1, 0.82, 0.4) end }
  Write(tooltip)
  over.owner, over.title = tooltip:GetOwner(), _G.GameTooltipTextLeft1:GetText()
end

-- The prestige of a player, for a list

-- name -> the time of it * 100 + the rank. One number for each, because there can be thousands.
local function Seen()
  return BN.Under(BN.Under(BN.db, "prestiges"), GetRealmName() or "?")
end

local function Data(name, ...)
  return BN.Call(BN.Part("PrestigeData", name), ...)
end

for _, kind in ipairs({ "SAY", "YELL", "EMOTE", "WHISPER", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL" }) do
  BN.On("CHAT_MSG_" .. kind, function(_, name, _, _, _, flag)
    -- "AFK" and the like stand in its place, and say nothing about it
    if not BN.ready or type(name) ~= "string" or name == "" or type(flag) ~= "string" or flag ~= "" and not match(flag, "^PR") then
      return
    end

    local seen, rank = Seen(), tonumber(match(flag, "^PR%a*(%d%d)$"))
    local before = seen[name] and seen[name] % 100

    seen[name] = rank and time() * 100 + rank or nil

    if rank ~= before and BN.PageOpen("friends") then
      BN.Changed()
    end
  end)
end

local function FromSetup(name)
  local key = lower(name)

  if not told[key] or GetTime() - told[key].at > SOON then
    local _, when = Given(name)

    told[key] = { at = GetTime(), prestiges = when and trees[key] and trees[key].prestiges or 0, when = when }
  end

  return told[key].prestiges, told[key].when
end

-- What's known of his prestige, or nil for none or when nobody knows: count, more = it can be more than that, rank, at = when that was said. It only ever goes up, so the highest one counts.
function NameTip.Prestige(name)
  local one = known[lower(name)]
  local count, at = FromSetup(name)
  local seen = Seen()[name]
  local rank = seen and seen % 100 or 0

  if lower(name) == lower(BN.name) then
    count, at, rank = BN.Mint.Done(), time(), 0
  elseif one and (one.prestiges or 0) >= count and one.prestiges then
    count, at = one.prestiges, one.counted
  end

  local own = count > 0 and tonumber((Data("GetRank", count))) or 0

  if rank > own then
    local ranks = BN.Part("PrestigeData", "Milestones")
    local first = type(ranks) == "table" and ranks[rank] and tonumber(ranks[rank].totalPrestiges) or nil

    return first, true, rank, floor(seen / 100)
  elseif count > 0 then
    return count, false, own, at
  end
end

-- the picture of a rank, or nil
function NameTip.Picture(rank)
  return rank > 0 and (Data("GetRankIcon", rank) or match(_G[format("CHAT_FLAG_PR%02d", rank)] or "", "^|T([^:|]+)")) or nil
end

-- "10", "8+", or "" when Ebonhold's list doesn't have that rank
function NameTip.Short(count, more)
  return count and count .. (more and "+" or "") or ""
end

-- picture and number for a line of text, or ""
function NameTip.Sign(name)
  local count, more, rank = NameTip.Prestige(name)
  local picture = rank and NameTip.Picture(rank)

  return rank and (picture and "|T" .. picture .. ":13:13:0:0|t " or "") .. NameTip.Short(count, more) or ""
end

-- the same in a sentence
function NameTip.Says(name)
  local count, more, rank, at = NameTip.Prestige(name)

  if not rank then
    return BN.Speak("No prestige, or nobody knows it yet. It shows when this player writes in a chat that you see, or has Bull Necessities %s or newer.", COUNTS)
  end

  local words = more and Count(name, rank) or not more and BN.Tongue(BN.Plural(count, "prestige", "prestiges")) or nil

  return (rank > 0 and BN.Speak("Prestige rank %d", rank) .. (words and ", " or "") or "") .. (words or "") .. (time() - (at or 0) >= 86400 and "\n" .. BN.Speak("Prestige from %s", Ago(at)) or "")
end

-- His addon gets asked when it's his turn, for the exact number. Only for a player who's on the screen, and only when it's sure that he has a version that tells it.
function NameTip.Want(name)
  local has = BN.opt.meet and lower(name) ~= lower(BN.name) and BN.Meet.Has(name)

  if type(has) ~= "string" or BN.Meet.Before(has, COUNTS) or BN.Meet.Why(name) == "gone" then
    return
  end

  local one = One(name)

  if one.asked or GetTime() - (one.wanted or -9999) < AGAIN or one.told and time() - one.told < FRESH then
    return
  end

  for index = #line, 1, -1 do
    if line[index] == name then
      table.remove(line, index)
    end
  end

  line[#line + 1] = name

  if #line > LINE then
    table.remove(line, 1)
  end
end

local function Ask(name)
  local one, now = One(name), GetTime()

  one.asked, one.at, one.next, askedAt = true, now, now + WAIT + SOON, now
  BN.Share.Whisper(name, QUESTION)
  BN.After(WAIT, function()
    if one.asked and one.at == now then
      one.asked, one.silent = nil, true
    end
  end)
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, who)
  local one = prefix == PREFIX and way == "WHISPER" and type(text) == "string" and who and known[lower(who)]

  -- only what was asked for
  if not one or not one.at or GetTime() - one.at > LATE then
    return
  end

  local prestiges = match(text, "^prs;(%d%d?%d?%d?)$")
  local harvest, growth, vitality = match(text, "^lvl;(%d%d?%d?%d?);(%d%d?%d?%d?);(%d%d?%d?%d?)$")

  if prestiges then
    one.prestiges, one.counted = tonumber(prestiges), time()
    BN.Changed()
  elseif harvest then
    one.levels, one.told, one.next = { tonumber(harvest), tonumber(growth), tonumber(vitality) }, time(), GetTime() + FRESH
    one.asked, one.old, one.empty, one.silent = nil, nil, nil, nil
  elseif text == "lvl;" then
    -- the server hasn't told him yet
    one.asked, one.old, one.empty, one.silent, one.next = nil, nil, true, nil, GetTime() + SOON
  elseif text == "none;" .. NameTip.ASKS then
    one.asked, one.old, one.empty, one.silent, one.next = nil, true, nil, nil, GetTime() + OLD
  end
end)

-- he comes back with another version, maybe
BN.Channel.OnLeft(function(name)
  local one = known[lower(name)]

  if one then
    one.asked, one.empty, one.silent = nil, nil, nil
    one.old, one.next = nil, one.old and -99 or one.next
  end
end)

-- While the mouse stays there: he's asked, and the answer comes into the tooltip that's open
local function Next()
  if #line == 0 then
    return
  elseif not BN.PageOpen("friends") or BN.FriendsAt() ~= "find" then
    line = {}
  elseif GetTime() - askedAt >= PAUSE then
    local name = table.remove(line)

    -- he may have left since then
    if BN.Meet.Why(name) ~= "gone" then
      One(name).wanted = GetTime()
      Ask(name)
    end
  end
end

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

  local _, words = over.lines(name)

  if words ~= over.words then
    GameTooltip:ClearLines()
    Write(GameTooltip)
    GameTooltip:Show()
  end
end

-- marks that are too old, and the oldest ones when there are too many
function NameTip.Tidy()
  local seen, list = Seen(), {}

  for name, one in pairs(seen) do
    if type(one) ~= "number" or time() - one / 100 > KEEP then
      seen[name] = nil
    else
      list[#list + 1] = name
    end
  end

  if #list > MOST then
    table.sort(list, function(a, b) return seen[a] > seen[b] end)

    for index = MOST + 1, #list do
      seen[list[index]] = nil
    end
  end
end

BN.Start(function()
  NameTip.Tidy()
  BN.Every(0.2, Watch)
  BN.Every(0.5, Next)
end)
