-- The way to Ebonhold's own addon, ProjectEbonhold. Everything about the call board, the Spirit Healer's contracts, Echoes, waystones and
-- the skill tree is read from there while the game runs, so it stays right after a patch. Whatever is missing there makes this addon know
-- less, but never break.

local _, BN = ...

local find, format, gmatch, lower, match, sub = string.find, string.format, string.gmatch, string.lower, string.match, string.sub

-- a part of it, or nil: Part("Callboard", "board")
local function Part(...)
  local at = _G.ProjectEbonhold

  for index = 1, select("#", ...) do
    if type(at) ~= "table" then
      return nil
    end

    at = at[select(index, ...)]
  end

  return at
end

-- calls one of its functions; an error in there is not ours
local function Call(run, ...)
  if type(run) ~= "function" then
    return nil
  end

  local ok, a, b, c = pcall(run, ...)

  if ok then
    return a, b, c
  end
end

BN.Part, BN.Call = Part, Call

-- words that Ebonhold's own windows show, in the language of this client
function BN.Theirs(text)
  local words = Part("L")
  local own = type(words) == "table" and words[text]

  return type(own) == "string" and own ~= "" and own or text
end

function BN.Loaded()
  return type(_G.ProjectEbonhold) == "table"
end

-- does this character own a part of the Toolbelt? nil as long as the server hasn't said
function BN.Owns(what)
  local state = Call(Part("ToolbeltService", "GetState"))

  if type(state) ~= "table" or not state.received or type(state.owned) ~= "table" then
    return nil
  end

  return state.owned[what] and true or false
end

-- a switch in Ebonhold's own options
function BN.Setting(name)
  local options = _G.ProjectEbonholdOptionsService

  return type(options) == "table" and type(options.GetSetting) == "function" and Call(options.GetSetting, options, name) or nil
end

-- the numbers of this run: ashes, rerolls, banishes, freezes
function BN.Run()
  local data = Call(Part("PlayerRunService", "GetCurrentData"))

  return type(data) == "table" and data or {}
end

-- Some things only come with the server's messages, because Ebonhold's addon keeps them to itself. A message is its number, a tab and the text. A
-- long one comes in pieces: the number, "@00AF", "001/003" and a piece, with tabs between them.

local PREFIX = "AAM0x9"
local pieces = {}
local hour, bonus                       -- the dungeons of your account in the last hour, and what the finder still has for you
local level, most                       -- the Torment that the dungeon finder is on, as a tier, and the highest one that it takes from you
local raiding                           -- the raid finder: 0 nothing, 1 you wait for a raid, 2 it has invited you, 3 you're in a raid that it has made
local enteredAt = 0
local bosses                            -- of the dungeon that you're in, as the server says them: { place = its name, cleared, { name, dead }, ... }

local READ = {
  -- "165": you've come into the dungeon with this number. The numbers are those of the dungeon finder.
  ["9"] = function(text)
    BN.entered, enteredAt = tonumber(text), GetTime()
    BN.Changed()
  end,
  -- "10|0|The Violet Hold~3000~1;...|...|1": how many are allowed, and for each one when its place is free again. A 0 at the end: no limit.
  ["1298"] = function(text)
    local most, list, held = match(text, "^(%d+)|[^|]*|([^|]*)|?[^|]*|?(%d*)")

    if not most then
      return
    end

    hour = { most = tonumber(most), free = held == "0", ends = {}, names = {} }

    for name, seconds in gmatch(list, "([^~;|]*)~(%d+)~") do
      hour.ends[#hour.ends + 1] = GetTime() + tonumber(seconds)
      hour.names[#hour.names + 1] = { at = hour.ends[#hour.ends], name = name }
    end

    table.sort(hour.ends)
    table.sort(hour.names, function(a, b) return a.at < b.at end)
    BN.Changed()
  end,
  -- "1|31|31|2|0|5|1|0|...": the tier that the dungeon finder is on, and the highest one that it takes from you. The fifth is 1 when today's first run is done, the eighth when
  -- this week's is.
  ["1250"] = function(text)
    local now, high, day, week = match(text, "^(%d+)|(%d+)|%d+|%d+|(%d)|%d+|%d+|(%d)")

    if day then
      level, most = tonumber(now), tonumber(high)
      bonus = { day = day == "0", week = week == "0" }
      BN.Changed()
    end
  end,
  -- "1|603|11|2|3|9|14|...": the first number says where you are with the raid finder
  ["1259"] = function(text)
    raiding = tonumber(match(text, "^(%d+)")) or raiding
  end,
  -- "OK,11": the finder is on that tier from now on. "FAIL,why". Your own question has the same number, and that's only the tier.
  ["1251"] = function(text)
    local word, rest = match(text, "^(%a+),(.*)$")

    if word == "OK" and tonumber(rest) then
      level = tonumber(rest)
    end

    if word then
      BN.Torment.Told(word == "OK" and level or nil)
      BN.Changed()
    end
  end,
  -- "The Deadmines|0|0|0|0|3|0|0|Rhahk'Zor~1~0;Cookie~1~0;Edwin VanCleef~0~0": the fourth is 1 when all are dead, and every boss has a 1 when it's
  -- dead, and one more when this week's loot of him is yours. In between is what it pays when all are dead: shards, orbs, a cache. Nothing at all: you're not in a dungeon.
  ["1293"] = function(text)
    local place, cleared, shards, orbs, cache, list = match(text, "^([^|]*)|[^|]*|[^|]*|([^|]*)|([^|]*)|([^|]*)|([^|]*)|[^|]*|(.*)$")

    bosses = nil

    for name, dead, looted in gmatch(list or "", "([^~;]+)~(%d)~?(%d?)") do
      bosses = bosses or { place = place, cleared = cleared == "1", shards = tonumber(shards), orbs = tonumber(orbs), cache = tonumber(cache) }
      bosses[#bosses + 1] = { name = match(name, "^%s*(.-)%s*$"), dead = dead == "1", looted = looted == "1" }
    end

    BN.Changed()
  end }

-- another part of this addon reads the messages with this number: read(text)
function BN.Hear(number, read)
  READ[number] = read
end

BN.On("CHAT_MSG_ADDON", function(prefix, text)
  local number, rest = match(prefix == PREFIX and text or "", "^(%d+)\t(.*)$")
  local read = number and READ[number]

  if not read then
    return
  end

  local key, index, all, piece = match(rest, "^@(%x+)\t(%x+)/(%x+)\t(.*)$")

  if key then
    local one = pieces[number]

    if not one or one.key ~= key then
      one = { key = key }
      pieces[number] = one
    end

    one[tonumber(index, 16)] = piece
    all = tonumber(all, 16)

    for part = 1, all do
      if not one[part] then
        return
      end
    end

    rest, pieces[number] = table.concat(one, "", 1, all), nil
  end

  read(rest)
end)

-- The server says it again after every loading screen. The number of the dungeon can come a moment before it's over.
BN.On("PLAYER_ENTERING_WORLD", function()
  bosses = nil

  if not IsInInstance() or GetTime() - enteredAt > 5 then
    BN.entered = nil
  end
end)

-- the server's name of the dungeon that you're in, always in English, and its list of the bosses. nil when it hasn't said anything.
function BN.BossList()
  if IsInInstance() and bosses then
    return bosses.place, bosses
  end
end

-- Is this name in a text as words of its own? "Ick" isn't in "a quick one".
function BN.Names(text, name)
  local first, last = nil, 0

  text, name = lower(text), lower(name)

  while name ~= "" do
    first, last = find(text, name, last + 1, true)

    if not first then
      return false
    elseif not find(sub(text, first - 1, first - 1), "%a") and not find(sub(text, last + 1, last + 1), "%a") then
      return true
    end
  end

  return false
end

-- Some contracts only name a boss, "Wanted: Loken". Is he one of those that the server names where you are?
function BN.WantsBoss(one)
  local text, own, _, list = format("%s %s", one.title or "", one.objectives or ""), (BN.InDungeon() or {}).bosses, BN.BossList()

  for _, boss in ipairs(list or {}) do
    if (not own or own[BN.Plain(boss.name)]) and BN.Names(text, boss.name) then
      return true
    end
  end

  return false
end

-- How it stands with the bosses: { dead, all, cleared, left = the names of those that are alive }, or nil. For a part of a dungeon only its own
-- count, if the server names all of them. about: what it's asked for, or else the one that you're in.
function BN.Bosses(about)
  local _, list = BN.BossList()

  if not list then
    return nil
  end

  about = about or BN.InDungeon()

  local count = { dead = 0, all = 0, left = {} }

  -- the server only names those of another part: then nobody knows how it stands with the ones of this
  local foreign = about and about.whole and about.bosses and (about.wing or 0) > 0

  for _, boss in ipairs(foreign and list or {}) do
    foreign = foreign and not about.bosses[BN.Plain(boss.name)] and BN.WingIn(boss.name, about.whole) ~= nil
  end

  if foreign and list[1] then
    return nil
  end

  for _, own in ipairs({ about and about.bosses or false, false }) do
    for _, boss in ipairs(count.all == 0 and list or {}) do
      if not own or own[BN.Plain(boss.name)] then
        count.all = count.all + 1

        if boss.dead then
          count.dead = count.dead + 1
        else
          count.left[#count.left + 1] = boss.name
        end
      end
    end
  end

  count.cleared = list.cleared or #count.left == 0

  return count
end

local MOST = 36                         -- so many letters fit

-- "High Inquisitor Whitemane" is Whitemane, and "Mutanus the Devourer" is Mutanus. "Shade of Eranikus" stays.
local function Brief(name)
  if find(name, " of ", 1, true) or find(name, "^The ") then
    return name
  end

  return match(name, "^(.-) the ") or match(name, "([^ ]+)$") or name
end

-- "A, B and C"
local function Join(left, short)
  local list = {}

  for index, name in ipairs(left) do
    list[index] = short and Brief(name) or name
  end

  return #list > 1 and table.concat(list, ", ", 1, #list - 1) .. BN.Tongue(" and ") .. list[#list] or list[1]
end

-- "Captain Greenskin and Edwin VanCleef", or with many "Sneed, Gilnid and 3 more"
function BN.BossesLeft(about)
  local count = BN.Bosses(about)
  local left = count and count.left or {}

  if #left < 2 then
    return left[1]
  end

  local all, brief = Join(left), Join(left, true)

  if #left <= 3 and #all <= MOST then
    return all
  elseif #left <= 3 and #brief <= MOST then
    return brief
  end

  local two = format("%s, %s and %d more", left[1], left[2], #left - 2)

  return #left > 2 and #two <= MOST and two or #left > 2 and format("%s, %s and %d more", Brief(left[1]), Brief(left[2]), #left - 2) or brief
end

-- How many dungeons your account has done in the last hour, in how many seconds the next one is free (nil when there's one now), and how many are
-- allowed. nil as long as the server hasn't said it.
function BN.DungeonHour()
  if not hour then
    return nil
  end

  local count, first = 0, nil

  for _, ends in ipairs(hour.ends) do
    if ends > GetTime() then
      count, first = count + 1, first or ends
    end
  end

  return count, not hour.free and count >= hour.most and first and first - GetTime() or nil, hour.most
end

-- the same one by one: { name, left = seconds until its place is free again }, the next one first. nil as long as the server hasn't said it.
function BN.DungeonPlaces()
  local list = hour and {}

  for _, one in ipairs(hour and hour.names or {}) do
    if one.at > GetTime() then
      list[#list + 1] = { name = one.name, left = one.at - GetTime() }
    end
  end

  return list
end

function BN.AskDungeonHour()
  if RequestRaidInfo then
    RequestRaidInfo()
  end
end

-- the tier that the dungeon finder is on, 1 is Normal, and the highest one that it takes from you. nil when it isn't known.
function BN.FinderLevel()
  return level, most
end

function BN.RaidQueue()
  return raiding
end

-- what the first run with the finder still brings at level 80: ten times the orbs today, and a cache this week. Both false when it isn't known.
function BN.FinderBonus()
  return bonus ~= nil and bonus.day, bonus ~= nil and bonus.week
end

-- The other addon that many players have can do some of this by itself, too: its folder, whether it does that right now, and its own way to switch
-- it off. The first only asks, the second only happens after your click.
local RIVALS = {
  board = { BN.OTHER .. "-AutoCallboard", function()
    local state = _G.AutoCallboardRuntime.state

    return state.autoClaim or state.autoCurrentZoneQuest or state.autoCurrentInstanceQuest
  end },
  echoes = { BN.OTHER .. "-EbonBuilds", function() return _G.EbonBuilds.Settings.AutomationOn() end, function() _G.EbonBuilds.Settings.SetAutomation(false) end },
  -- it decides about the Echo out of your memory even while it doesn't take any others
  memory = { BN.OTHER .. "-EbonBuilds", function() return _G.EbonBuilds.Settings.SouvenirsOn() end, function() _G.EbonBuilds.Settings.SetSouvenirs(false) end },
  tree = { BN.OTHER .. "-SkilltreeAutoload", function() return _G.SkillTreeAutoLoad.Data.IsAutoAdd() end, function() _G.SkillTreeAutoLoad.Data.SetAutoAdd(false) end },
}

-- does it do the same by itself right now? It can be switched on and off while the game runs, so this looks every time.
function BN.Rival(what)
  if type(_G[BN.OTHER]) ~= "table" or not IsAddOnLoaded(RIVALS[what][1]) then
    return false
  end

  local ok, on = pcall(RIVALS[what][2])

  return ok and on and true or false
end

-- Two at once would use up each other's rerolls and ashes. So as long as both are on the pointer asks which one stays, and this addon waits.
-- does: "takes Echoes", off = what "Leave it on" does here
function BN.RivalView(what, does, off)
  if not BN.Rival(what) then
    return nil
  end

  return { title = format("Another addon %s, too", does), line = "two at once get in each other's way", sign = "Head", button = { "Switch it off", function()
    pcall(RIVALS[what][3])
    BN.Say(BN.Rival(what) and "I couldn't switch it off. The other addon's own window has the switch." or "It's off in the other addon, and I do it now. Its own window has the switch.")
    BN.Changed()
  end, "Switches it off in the other addon, for this character. Then I do it." }, other = { "Leave it on", function()
    off()
    BN.Changed()
  end, "The other addon goes on, and I leave it alone." } }
end
