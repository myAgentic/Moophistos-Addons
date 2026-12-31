-- What the game knows about the guild: its ranks with their rights, its members, and the lines in chat that say who was moved.

local ADDON, MR = ...

local format = string.format

MR.VERSION = GetAddOnMetadata(ADDON, "Version")
-- which files belong to this version, the .toc has the same code, see Size.lua
MR.LIST = "19a5f5d1"
MooSize.Files(ADDON, "MooRanks", MR.LIST)
MR.FEWEST, MR.MOST = 5, 10              -- ranks that a guild can have
MR.LETTERS = 15                         -- in the name of a rank

local FLAGS, UNUSED = 17, 14            -- the rights of a rank; the game no longer uses number 14
local PAGE = 6                          -- tabs of the guild bank on one page

local members, byName = {}, {}
local page, tabs = 0, nil               -- of the guild bank, see below

function MR.Say(text, ...)
  DEFAULT_CHAT_FRAME:AddMessage("|cffe8a33dMooRanks:|r " .. (select("#", ...) > 0 and format(text, ...) or text))
end

function MR.Plural(count, word)
  return format("%d %s%s", count, word, count == 1 and "" or "s")
end

function MR.GuildKey()
  local name = GetGuildInfo("player")

  return name and GetRealmName() .. "/" .. name
end

-- 1 is the Guild Master, 2 the rank below that, and so on. The game counts from 0 in some places and from 1 in others.
function MR.MyRank()
  local _, _, rank = GetGuildInfo("player")

  return rank and rank + 1
end

function MR.RankCount()
  return GuildControlGetNumRanks() or 0
end

function MR.RankName(rank)
  return rank >= 1 and rank <= MR.RankCount() and GuildControlGetRankName(rank) or ""
end

-- The guild bank. On Ebonhold it can have 16 tabs, but the game only knows six at once. So the server shows them in pages, and
-- the rights of a rank are always those for the tabs of the page that is open.

function MR.WatchBank()
  if GuildBank_OnPacket then
    hooksecurefunc("GuildBank_OnPacket", function(hex)
      if type(hex) == "string" and hex:sub(1, 2) == "01" then
        page, tabs = tonumber(hex:sub(3, 4), 16) or 0, tonumber(hex:sub(5, 6), 16)
      end
    end)
  end
end

function MR.BankPage()
  return page
end

function MR.BankPages()
  return GuildBankSetPage and tabs and tabs > PAGE and math.ceil(tabs / PAGE) or 1
end

-- true if the number of tabs is known, or if there's nothing to know
function MR.BankKnown()
  return not GuildBankSetPage or tabs ~= nil
end

function MR.AskBank(number)
  GuildBankSetPage(number)
end

local function TabsOnPage()
  local known = GetNumGuildBankTabs() or 0

  if tabs then
    known = math.max(known, tabs - page * PAGE)
  end

  return math.min(known, PAGE)
end

-- The ranks. The game's own window for them works on the same selection as we do. If it didn't find its rank selected again, it would
-- save its changes to ours.
local function Unpick()
  local shown = GuildControlPopupFrameDropDown and GuildControlPopupFrameDropDown.selectedID or 1

  GuildControlSetRank(math.max(1, math.min(shown, MR.RankCount())))
end

local function On(value)
  return value and value ~= 0 and true or false
end

-- A rank with everything that belongs to it. Give it the table from before to add the rights for another page of the bank.
function MR.ReadRank(index, rank)
  rank = rank or { flags = {}, tabs = {} }
  GuildControlSetRank(index)
  rank.name = GuildControlGetRankName(index)
  rank.gold = tonumber(GetGuildBankWithdrawLimit()) or 0

  for flag = 1, FLAGS do
    rank.flags[flag] = On((select(flag, GuildControlGetRankFlags())))
  end

  for tab = 1, TabsOnPage() do
    local view, deposit, text, items = GetGuildBankTabPermissions(tab)

    rank.tabs[page * PAGE + tab] = { On(view), On(deposit), On(text), tonumber(items) or 0 }
  end

  Unpick()

  return rank
end

function MR.WriteRank(index, rank)
  GuildControlSetRank(index)

  for flag = 1, FLAGS do
    if flag ~= UNUSED then
      GuildControlSetRankFlag(flag, rank.flags[flag] and 1 or nil)
    end
  end

  SetGuildBankWithdrawLimit(rank.gold)

  for tab = 1, TabsOnPage() do
    local rights = rank.tabs[page * PAGE + tab]

    if rights then
      for right = 1, 3 do
        SetGuildBankTabPermissions(tab, right, rights[right] and 1 or 0)
      end

      SetGuildBankTabWithdraw(tab, rights[4])
    end
  end

  GuildControlSaveRank(rank.name)
  Unpick()
end

function MR.EmptyRank(name)
  local rank = { name = name, gold = 0, flags = {}, tabs = {} }

  for flag = 1, FLAGS do
    rank.flags[flag] = false
  end

  return rank
end

-- do both let you do the same?
function MR.SameRights(one, other)
  if one.gold ~= other.gold then
    return false
  end

  for flag = 1, FLAGS do
    if flag ~= UNUSED and one.flags[flag] ~= other.flags[flag] then
      return false
    end
  end

  for tab, rights in pairs(one.tabs) do
    local theirs = other.tabs[tab]

    for right = 1, 4 do
      if theirs and theirs[right] ~= rights[right] then
        return false
      end
    end
  end

  return true
end

-- Two ranks below each other with the same name and the same rights? Then a change was interrupted, and nothing saved how far it got: the
-- game only writes the settings of an addon at a logout, not in a crash. Returns the number of the upper one.
function MR.Twins()
  -- looking at the rights would throw away what somebody is changing in the game's own window right now
  if GuildControlPopupFrame and GuildControlPopupFrame:IsShown() then
    return
  end

  for index = 2, MR.RankCount() - 1 do
    if MR.RankName(index) == MR.RankName(index + 1) and MR.SameRights(MR.ReadRank(index), MR.ReadRank(index + 1)) then
      return index
    end
  end
end

-- The members. The list here follows the lines in chat, because the game's own one is only as new as the last answer of the server.

-- The game only gives out the members that its own list shows, so that one has to show the offline ones, too. This takes it back later.
local wasHidden = false

function MR.ShowOffline()
  if not GetGuildRosterShowOffline() then
    wasHidden = true
    SetGuildRosterShowOffline(true)
  end
end

function MR.HideOffline()
  if wasHidden and not MR.Shown() then
    wasHidden = false
    SetGuildRosterShowOffline(false)
  end
end

local function DaysAway(index)
  local years, months, days, hours = GetGuildRosterLastOnline(index)

  return (years or 0) * 365 + (months or 0) * 30 + (days or 0) + (hours or 0) / 24
end

local function Add(member)
  members[#members + 1] = member
  byName[member.name] = member
end

function MR.ReadMembers()
  members, byName = {}, {}

  for index = 1, GetNumGuildMembers(true) or 0 do
    local name, _, rank, level, _, _, note, officerNote, online, _, class = GetGuildRosterInfo(index)

    if name and not byName[name] then
      Add({ name = name, rank = rank + 1, level = level or 0, class = class, note = note or "", officerNote = officerNote or "",
        online = online and true or false, away = online and 0 or DaysAway(index) })
    end
  end
end

function MR.Members()
  return members
end

function MR.Member(name)
  return byName[name]
end

function MR.CountIn(rank)
  local count = 0

  for _, member in ipairs(members) do
    if member.rank == rank then
      count = count + 1
    end
  end

  return count
end

-- somebody in that rank, but not yourself
function MR.FirstIn(rank)
  local me = UnitName("player")

  for _, member in ipairs(members) do
    if member.rank == rank and member.name ~= me then
      return member.name
    end
  end
end

function MR.Joined(name)
  if not byName[name] then
    Add({ name = name, rank = MR.RankCount(), level = 0, note = "", officerNote = "", online = true, away = 0 })
  end
end

function MR.Left(name)
  for index, member in ipairs(members) do
    if member.name == name then
      table.remove(members, index)
      byName[name] = nil
      return
    end
  end
end

-- The lines. Turns one of the game's texts, like "%s has demoted %s to %s.", into something that reads such a line and returns what
-- stands in the gaps, in the order of the English text. Names of players have no spaces, those of ranks can have some.
local function Reader(text)
  local order, count = {}, 0
  local pattern = text:gsub("%%(%d?)%$?s", function(number)
    count = count + 1
    order[count] = tonumber(number) or count

    return "\1"
  end):gsub("%p", "%%%0")

  count = 0
  pattern = pattern:gsub("\1", function()
    count = count + 1

    return order[count] == 3 and "(.+)" or "(%S+)"
  end)

  return function(line)
    local found = { line:match(pattern) }
    local gaps = {}

    for index, words in ipairs(found) do
      gaps[order[index] or index] = words
    end

    return found[1], gaps
  end
end

-- what the line means, and which gap has the player it is about
local LINES = {
  { "promoted", Reader(ERR_GUILD_PROMOTE_SSS), 2 },
  { "demoted", Reader(ERR_GUILD_DEMOTE_SSS), 2 },
  { "joined", Reader(ERR_GUILD_JOIN_S), 1 },
  { "left", Reader(ERR_GUILD_REMOVE_SS), 1 },
  { "left", Reader(ERR_GUILD_LEAVE_S), 1 },
  { "high", Reader(ERR_GUILD_RANK_TOO_HIGH_S), 1 },
  { "low", Reader(ERR_GUILD_RANK_TOO_LOW_S), 1 },
  { "gone", Reader(ERR_GUILD_PLAYER_NOT_IN_GUILD_S), 1 },
  { "gone", Reader(ERR_GUILD_PLAYER_NOT_FOUND_S), 1 },
  { "rights", Reader(ERR_GUILD_PERMISSIONS) },
  { "busy", Reader(ERR_GUILD_RANKS_LOCKED) },
  { "busy", Reader(ERR_GUILD_INTERNAL) },
}

-- returns what happened, to whom, by whom, and the name of the new rank
function MR.ReadLine(line)
  line = line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h%[(.-)%]|h", "%1"):gsub("|H.-|h(.-)|h", "%1")

  for _, kind in ipairs(LINES) do
    local found, gaps = kind[2](line)

    if found then
      return kind[1], kind[3] and gaps[kind[3]], kind[3] == 2 and gaps[1] or nil, gaps[3]
    end
  end
end
