-- Friends, the guild, and players that you look for: what the game knows of them, in one shape for the page PageFriends.lua. Nothing is written to anybody from here without a click of yours.

local _, BN = ...

local floor, max = math.floor, math.max
local lower = string.lower

local AGAIN = 12                        -- seconds until the server is asked for a list again
local SEARCH = 6                        -- and between two searches, or it doesn't answer

local Folk = {}

BN.Folk = Folk

local files                             -- "Magier" -> "MAGE"
local found, looking = {}, nil          -- what the last search has brought, and { words, at } while one is on its way
local asked = { friends = -99, guild = -99, find = -99 }

local function FileOf(class)
  if not files then
    files = {}

    for _, list in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
      for file, name in pairs(list) do
        files[name] = file
      end
    end
  end

  return files[class or ""] or RAID_CLASS_COLORS[class or ""] and class or nil
end

-- { name, class, level, zone, on, status = "<AFK>" or "", note, kind = "friend" }
function Folk.Friends()
  local list = {}

  for index = 1, GetNumFriends and GetNumFriends() or 0 do
    local name, level, class, zone, on, status, note = GetFriendInfo(index)

    if name then
      list[#list + 1] = { name = name, class = FileOf(class), level = tonumber(level) or 0, zone = on and zone or nil, on = on and true or false, status = status or "", note = note or "", kind = "friend", index = index }
    end
  end

  return list
end

-- the same, and rank, order = the number of the rank with 0 for the leader, officer = the officers' note, away = days since the last login
function Folk.Guild()
  local list = {}

  for index = 1, IsInGuild and IsInGuild() and GetNumGuildMembers(true) or 0 do
    local name, rank, order, level, _, zone, note, officer, on, status, class = GetGuildRosterInfo(index)

    if name then
      local years, months, days, hours

      if not on and GetGuildRosterLastOnline then
        years, months, days, hours = GetGuildRosterLastOnline(index)
      end

      list[#list + 1] = { name = name, class = class, level = tonumber(level) or 0, zone = on and zone or nil, on = on and true or false, status = status or "", note = note or "", officer = officer or "", rank = rank,
        order = tonumber(order) or 0, kind = "guild", index = index, away = years and years * 365 + months * 30 + days + (hours or 0) / 24 or nil }
    end
  end

  return list
end

function Folk.Found()
  return found, looking
end

-- Somebody by name, wherever he is. kind: where to look first
function Folk.Of(name, kind)
  local lists = { friend = Folk.Friends, guild = Folk.Guild, find = Folk.Found }

  for _, one in ipairs({ kind or "friend", "friend", "guild", "find" }) do
    for _, player in ipairs((lists[one]())) do
      if lower(player.name) == lower(name or "") then
        return player
      end
    end
  end
end

-- Asks the server for a list. It says when it's there by itself.
function Folk.Ask(kind)
  if kind == "find" or GetTime() - (asked[kind] or -99) < AGAIN then
    return
  end

  asked[kind] = GetTime()

  if kind == "friends" and ShowFriends then
    ShowFriends()
  elseif kind == "guild" and IsInGuild and IsInGuild() then
    -- the ones who aren't online only come with this
    if SetGuildRosterShowOffline then
      SetGuildRosterShowOffline(true)
    end

    GuildRoster()
  end
end

-- Looks for players who are online, like /who. Returns false and why when it can't right now.
function Folk.Search(words)
  words = strtrim(words or "")

  if words == "" then
    return false, "Type a name, a class, a place or a guild first."
  elseif GetTime() - asked.find < SEARCH then
    return false, "The server only answers one search every few seconds. Try again in a moment."
  end

  asked.find, looking = GetTime(), { words = words, at = GetTime() }

  -- the answer goes to the windows and not into the chat
  if SetWhoToUI then
    SetWhoToUI(1)
  end

  SendWho(words)
  BN.Changed()

  return true
end

BN.On("WHO_LIST_UPDATE", function()
  if not looking then
    return
  end

  found, looking = {}, nil

  for index = 1, GetNumWhoResults() or 0 do
    local name, guild, level, race, _, zone, class = GetWhoInfo(index)

    if name then
      found[#found + 1] = { name = name, class = class, level = tonumber(level) or 0, zone = zone, on = true, status = "", note = "", guild = guild ~= "" and guild or nil, race = race, kind = "find", index = index }
    end
  end

  if SetWhoToUI then
    SetWhoToUI(0)
  end

  BN.Changed()
end)

-- "3 days", "2 months", or nil for somebody who's online or when nobody knows
function Folk.Away(player)
  local days = player.away

  if not days then
    return nil
  elseif days < 1 then
    return BN.Plural(max(1, floor(days * 24)), "hour")
  elseif days < 60 then
    return BN.Plural(floor(days), "day")
  end

  return BN.Plural(floor(days / 30), "month")
end

function Folk.IsFriend(name)
  local player = Folk.Of(name, "friend")

  return player ~= nil and player.kind == "friend" and player or nil
end

-- who has this addon, too, and plays right now
function Folk.Has(name)
  local herd = _G.MooHerd

  return herd and herd.Uses and herd:Uses("B", name) and true or false
end

-- a number that says where somebody is in the list again: the game counts them anew all the time
local function IndexOf(list, name)
  for _, player in ipairs(list) do
    if player.name == name then
      return player.index
    end
  end
end

function Folk.Note(player, text)
  if player.kind == "guild" then
    local index = IndexOf(Folk.Guild(), player.name)

    if index then
      GuildRosterSetPublicNote(index, string.sub(text, 1, 31))
      GuildRoster()
    end
  else
    local index = IndexOf(Folk.Friends(), player.name)

    if index and SetFriendNotes then
      SetFriendNotes(index, string.sub(text, 1, 48))
      ShowFriends()
    end
  end
end

local soon = false                      -- a big guild tells about itself many times in a row

for _, event in ipairs({ "FRIENDLIST_UPDATE", "GUILD_ROSTER_UPDATE", "PLAYER_GUILD_UPDATE" }) do
  BN.On(event, function()
    if not soon and BN.PageOpen("friends") then
      soon = true
      BN.After(0.3, function()
        soon = false
        BN.Changed()
      end)
    end
  end)
end
