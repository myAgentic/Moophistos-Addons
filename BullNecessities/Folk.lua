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
local waits                             -- the words of a search that has to wait a moment
local deaf = false                      -- the game's own window doesn't hear of the answer right now
local herd = { at = -999, names = {} }  -- who's in the hidden channel: name in small letters -> when the server has said so, and when it was asked the last time
local ROLL, KEEPS = 90, 600             -- seconds until it's asked again, and that such a name counts
local LOST = 9                          -- seconds until an answer isn't worth waiting for any more
local everyone                          -- { line = the questions that are left, done, list, names, on, asks = the one that's on its way, online }, see Folk.Everyone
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

-- Looks for players who are online, like /who. The server only answers one search every few seconds, so the next one waits for its turn. Returns false and why when there's nothing to look for.
--
-- The game's own window comes up with every answer. When it was this addon that has asked, it doesn't hear of it.
local function Deaf(on)
  local frame = _G.FriendsFrame

  if type(frame) ~= "table" or on == deaf then
    return
  elseif on then
    deaf = frame:IsEventRegistered("WHO_LIST_UPDATE") and true or false

    if deaf then
      frame:UnregisterEvent("WHO_LIST_UPDATE")
    end
  else
    deaf = false
    frame:RegisterEvent("WHO_LIST_UPDATE")
  end
end

local function Send(words, run)
  asked.find, looking = GetTime(), { words = words, at = GetTime(), run = run }
  Deaf(true)

  -- the answer goes to the windows and not into the chat
  if SetWhoToUI then
    SetWhoToUI(1)
  end

  SendWho(words)
  BN.Changed()
end

local function May()
  return not looking and GetTime() - asked.find >= SEARCH
end

function Folk.Search(words)
  words = strtrim(words or "")

  if words == "" then
    return false, "Type a name, a class, a place or a guild first."
  end

  Folk.Roll()

  -- that one is about somebody else now
  if everyone then
    everyone.on = false
  end

  if May() then
    waits = nil
    Send(words)
  else
    waits = words
    BN.Changed()
  end

  return true
end

-- is one on its way, or about to be?
function Folk.Waits()
  return waits ~= nil or looking ~= nil and not looking.run
end

local function Answer()
  local list = {}

  for index = 1, GetNumWhoResults() or 0 do
    local name, guild, level, race, _, zone, class = GetWhoInfo(index)

    if name then
      list[#list + 1] = { name = name, class = class, level = tonumber(level) or 0, zone = zone, on = true, status = "", note = "", guild = guild ~= "" and guild or nil, race = race, kind = "find", index = index }
    end
  end

  return list, max(#list, select(2, GetNumWhoResults()) or 0)
end

local function Over()
  looking = nil

  if SetWhoToUI then
    SetWhoToUI(0)
  end

  -- not in the middle of the same answer
  BN.After(0.2, function()
    if not looking then
      Deaf(false)
    end
  end)
  BN.Changed()
end

BN.On("WHO_LIST_UPDATE", function()
  local one = looking

  if not one then
    return
  end

  local list, all = Answer()

  if one.run then
    BN.Safe(one.run, list, all)
  else
    found = list
  end

  Over()
end)

-- Who has this addon

-- Whoever has one of Moophisto's addons is in the hidden channel, and the server has the list of them. Most of them say themselves what they have (Herd.lua). It's asked at most every one and a half minutes, and only
-- when somebody looks for players.
function Folk.Roll()
  local other = _G.MooHerd

  if GetTime() - herd.at >= ROLL and other and other.Inside and other:Inside() and ListChannelByName then
    herd.at = GetTime()

    -- the newer room has nearly everybody in it, the open one those with an older version
    for _, room in ipairs(other:Rooms()) do
      ListChannelByName((select(2, GetChannelName(room))) or room)
    end
  end
end

BN.On("CHAT_MSG_CHANNEL_LIST", function(text, _, _, channel)
  if type(text) ~= "string" or type(channel) ~= "string" or not string.find(channel, "MooHerd", 1, true) then
    return
  end

  herd.heard = GetTime()

  for name in string.gmatch(text, "[^%s,]+") do
    -- a sign in front of a name says that somebody owns the channel or may moderate it
    herd.names[lower((string.gsub(name, "^[%*@%+#]+", "")))] = GetTime()
  end

  BN.Changed()
end)

local OTHERS = { "C", "F", "M", "T" }   -- the other addons, see Herd.lua
local curious = {}                      -- those that are in the channel but haven't said yet what they have: they get asked, one after the other

-- Does this player have it? true, false, or nil as long as nobody knows. ask: his addon gets asked, but only when he's sure to have one of Moophisto's.
function Folk.Uses(name, ask)
  local other, has = _G.MooHerd, BN.Meet.Has(name)
  local at = herd.names[lower(name or "")]

  if name == BN.name or has then
    return true
  elseif has == false or not other then
    return false
  elseif at and GetTime() - at < KEEPS then
    for _, letter in ipairs(OTHERS) do
      if other:Uses(letter, name) then
        return false
      end
    end

    if ask and not curious[name] then
      curious[name] = true
      curious[#curious + 1] = name
    end

    return nil
  end

  -- the list has come, and he isn't on it
  if herd.heard and GetTime() - herd.heard < KEEPS then
    return false
  end

  return nil
end

BN.Start(function()
  BN.Every(0.5, function()
    local name = table.remove(curious, 1)

    if name then
      BN.Meet.Has(name, true)
    end
  end)
end)

-- Everybody who's online, only for Moophisto himself with his own key. One answer has at most fifty names, so it goes by classes, then by levels, then by races, until none of the answers is too long.
local LEVELS = { { 1, 9 }, { 10, 29 }, { 30, 59 }, { 60, 79 }, { 80, 80 } }
local RACES = { "Orc", "Undead", "Tauren", "Troll", "Blood Elf", "Human", "Dwarf", "Night Elf", "Gnome", "Draenei" }
local FULL = 49

local function Words(one)
  local words = {}

  words[#words + 1] = one.low and one.low .. "-" .. one.high or nil
  words[#words + 1] = one.class and "c-\"" .. one.class .. "\"" or nil
  words[#words + 1] = one.race and "r-\"" .. one.race .. "\"" or nil
  words[#words + 1] = one.letter and "n-\"" .. one.letter .. "\"" or nil

  return table.concat(words, " ")
end

-- the parts of a question whose answer was too long
local function Split(one)
  local list = {}

  local function Add(more)
    local part = { class = one.class, low = one.low, high = one.high, race = one.race }

    for key, value in pairs(more) do
      part[key] = value
    end

    list[#list + 1] = part
  end

  if not one.class then
    for _, class in pairs(_G.LOCALIZED_CLASS_NAMES_MALE or {}) do
      Add({ class = class })
    end
  elseif not one.low then
    for _, levels in ipairs(LEVELS) do
      Add({ low = levels[1], high = levels[2] })
    end
  elseif one.low < one.high then
    local middle = floor((one.low + one.high) / 2)

    Add({ high = middle })
    Add({ low = middle + 1 })
  elseif not one.race then
    for _, race in ipairs(RACES) do
      Add({ race = race })
    end
  elseif not one.letter then
    for letter in string.gmatch("aeiouy", ".") do
      Add({ letter = letter })
    end
  end

  return list
end

function Folk.Everyone(on)
  if not BN.Quick.Allowed() then
    return
  elseif on == false or on == nil and everyone and everyone.on then
    if everyone then
      everyone.on = false
    end
  else
    everyone = { line = { {} }, done = 0, list = {}, names = {}, on = true, at = GetTime() }
    found = everyone.list
    Folk.Roll()
  end

  BN.Changed()
end

-- { done, all = so many questions, on, online = so many the server has said }, or nil
function Folk.Progress()
  return everyone and { done = everyone.done, all = everyone.done + #everyone.line + (everyone.asks and 1 or 0), on = everyone.on, online = everyone.online, list = everyone.list } or nil
end

BN.Start(function()
  BN.Every(0.5, function()
    -- no answer has come
    if looking and GetTime() - looking.at > LOST then
      local one = looking

      Over()

      if one.run then
        one.run(nil)
      end
    end

    if waits and May() then
      local words = waits

      waits = nil
      Send(words)
    elseif everyone and everyone.on and not everyone.asks and May() then
      local all, one = everyone, table.remove(everyone.line, 1)

      if not one then
        all.on = false
        BN.Changed()
        return
      end

      all.asks = one
      Send(Words(one), function(list, count)
        all.asks = nil

        if not list then
          -- it was lost on the way, so once more
          one.tries = (one.tries or 0) + 1

          if one.tries < 3 then
            table.insert(all.line, 1, one)
          end

          return
        end

        all.done, all.online = all.done + 1, all.online or count

        for _, player in ipairs(list) do
          if not all.names[player.name] then
            all.names[player.name] = true
            all.list[#all.list + 1] = player
          end
        end

        for _, part in ipairs((count >= FULL or count > #list) and Split(one) or {}) do
          all.line[#all.line + 1] = part
        end
      end)
    end
  end)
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
  local other = _G.MooHerd

  return other and other.Uses and other:Uses("B", name) and true or false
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
