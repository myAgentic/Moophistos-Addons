-- What other players have. Many of them have an addon that tells the others their builds, talents and glyphs through a hidden channel. It keeps all
-- of that, and hands it out at a door that's meant for other addons. Whoever doesn't have it gets what Ear.lua has heard in that channel.

local ADDON, BN = ...

local abs, floor, min = math.abs, math.floor, math.min
local byte, find, gmatch, match, sub = string.byte, string.find, string.gmatch, string.match, string.sub

local THEIRS = "EbonBuilds"             -- the part of it that has the builds
local FORMAT = "3"                      -- the only way of writing them that's read here
local FIRST = 200000                    -- the numbers of Echoes begin here
local SLICE = 40                        -- so many players are read at a time, so that nobody notices
local YEAR = 300 * 86400                -- a time that's further back isn't one
local AGAIN = 300                       -- seconds until all are read again
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local Api = {}

BN.Api = Api

local builds = {}                       -- class -> { { by, slot, echoes = { { number, count }, ... }, locked = { number, ... } }, ... }
local job                               -- what is being read: { names, at, class, list }
local readAt = {}                       -- class -> when that was done last
local earOf = {}                        -- class -> which state of what Ear.lua has heard is in there

-- 64 signs stand for the numbers 0 to 63, four of them for an Echo and one more for how often one has it
local value = {}

for index, range in ipairs({ { "0", 10, 0 }, { "A", 26, 10 }, { "a", 26, 36 }, { "-", 1, 62 }, { "_", 1, 63 } }) do
  for step = 0, range[2] - 1 do
    value[byte(range[1]) + step] = range[3] + step
  end
end

local function Number(text, at)
  local number = 0

  for place = at, at + 3 do
    local one = value[byte(text, place) or 0]

    if not one then
      return nil
    end

    number = number * 64 + one
  end

  return FIRST + number
end

Api.Number = Number

-- That door is only for addons that say who they are. New versions have nothing to do with it any more: there's one small sign for them, see Herd.lua.
BN.On("PLAYER_LOGIN", function()
  local api = _G[BN.OTHER]

  if type(api) == "table" and type(api.NewAddon) == "function" then
    pcall(function() BN.EbonHandle = api:NewAddon(ADDON, nil, nil, { icon = BN.ART .. "Icon" }) end)
  end
end)

local function Handle()
  local handle = BN.EbonHandle

  return type(handle) == "table" and type(handle.SharedNames) == "function" and type(handle.GetShared) == "function" and handle or nil
end

-- is there somebody to ask?
function Api.Ready()
  return Handle() ~= nil or BN.Ear.On()
end

-- one build out of its two texts, or nil when they make no sense
local function Decode(name, slot, locked, echoes)
  if #echoes < 5 or #echoes % 5 ~= 0 or #locked % 4 ~= 0 or #echoes > 800 then
    return nil
  end

  local build = { by = name, slot = tonumber(slot), echoes = {}, locked = {} }

  for at = 1, #echoes, 5 do
    local id, count = Number(echoes, at), value[byte(echoes, at + 4) or 0]

    if not id or not count or count == 0 then
      return nil
    end

    build.echoes[#build.echoes + 1] = { id, count }
  end

  for at = 1, #locked, 4 do
    build.locked[#build.locked + 1] = Number(locked, at)
  end

  return build
end

-- text: what that addon has of a player. state: the time at which he has made it. All of it goes to what Ear.lua has heard, too, so it stays when that addon is gone one day.
local function ReadPlayer(text, state, class, list)
  local version, name, number, all = match(text, "^(%d+)|([^|]+)|(%d+)|(.*)$")

  if version ~= FORMAT or CLASSES[tonumber(number)] ~= class or name == BN.name then
    return
  end

  local at, heard = tonumber(state), {}

  -- older versions of it only count
  at = at and abs(time() - at) < YEAR and min(at, time()) or nil

  for one in gmatch(all, "[^;]+") do
    local slot, locked, echoes = match(one, "^(%d+),[^,]*,[^,]*,([^,]*),([^,]*)$")
    local build = slot and Decode(name, slot, locked, echoes)

    if build then
      build.at = at
      list[#list + 1], heard[#heard + 1] = build, { slot, echoes, locked }
    end
  end

  if at then
    BN.Ear.Keep(class, name, floor(at / 86400), heard)
  end
end

local function Work()
  local handle = job and Handle()

  if not handle then
    job = nil
    return
  end

  for index = job.at, job.at + SLICE - 1 do
    local name = job.names[index]
    local text, state

    if name and find(name, "^p_") then
      text, state = BN.Call(handle.GetShared, handle, name, THEIRS)
    end

    if type(text) == "string" and text ~= "" then
      ReadPlayer(text, state, job.class, job.list)
    end
  end

  job.at = job.at + SLICE

  if job.at > #job.names then
    local there = {}

    for _, one in ipairs(job.list) do
      there[one.by] = true
    end

    -- and whoever that addon doesn't know, but was heard before
    BN.Ear.Clean(job.class)

    for _, one in ipairs((BN.Ear.Builds(job.class))) do
      local build = not there[one.by] and one.by ~= BN.name and Decode(one.by, one.slot, one.locked, one.echoes)

      if build then
        build.at, job.list[#job.list + 1] = one.day * 86400, build
      end
    end

    builds[job.class], readAt[job.class], job = job.list, GetTime(), nil
    BN.Changed()
  else
    BN.After(0.05, Work)
  end
end

local NONE = {}

-- They are read a few at a time, so the first answer is an empty list, and the pages hear of it when it's complete.
local function Live(class)
  local handle = Handle()

  if not handle then
    local heard, state = BN.Ear.Builds(class)

    if earOf[class] ~= state then
      earOf[class], builds[class] = state, {}

      for _, one in ipairs(heard) do
        local build = Decode(one.by, one.slot, one.locked, one.echoes)

        if build then
          build.at, builds[class][#builds[class] + 1] = one.day * 86400, build
        end
      end
    end

    return builds[class], false
  end

  if handle and not job and (not readAt[class] or GetTime() - readAt[class] > AGAIN) then
    local names = BN.Call(handle.SharedNames, handle, THEIRS)

    readAt[class] = GetTime()

    if type(names) == "table" and names[1] then
      job = { names = names, at = 1, class = class, list = {} }
      BN.After(0.05, Work)
    end
  end

  return builds[class] or NONE, job ~= nil and job.class == class
end

-- The builds of the other players of a class: those that you've heard of, and after them the ones that were known when this addon was made, see Data/Players.lua, as long as nothing newer has been
-- heard of that player. at: when he has said it. The second value: is it still being read?
local both = {}                         -- class -> { of = the ones that you've heard of, list = all }

function Api.Builds(class)
  local live, reading = Live(class)

  if not both[class] or both[class].of ~= live then
    local known, all = {}, {}

    for _, one in ipairs(live) do
      known[one.by], all[#all + 1] = true, one
    end

    for _, text in ipairs(BN.PLAYERS and BN.PLAYERS[class] or {}) do
      local name, slot, day, echoes, locked = match(text, "^([^|]+)|(%d+)|(%d+)|([^|]*)|([^|]*)$")
      local build = name and name ~= BN.name and not known[name] and Decode(name, slot, locked, echoes)

      if build then
        -- "Dec 23", like the ones from the website
        build.day, all[#all + 1] = (string.gsub(date("!%b %d", tonumber(day) * 86400), " 0", " ")), build
      end
    end

    both[class] = { of = live, list = all }
  end

  return both[class].list, reading
end

-- Talents and glyphs, only for your own class, and only while its part for them is switched on: { { role = "tank"/"healer"/"dps", n = players with
-- exactly these, talents = text or glyphs = { six spells } }, ... }, the most used first
local function Shared(what, field, turn)
  local theirs, list = _G[BN.OTHER], {}
  local all = type(theirs) == "table" and type(theirs.Talents) == "table" and BN.Call(theirs.Talents[what])

  for _, one in ipairs(type(all) == "table" and all or {}) do
    local mine = type(one) == "table" and type(one[field]) == "table" and turn(one[field])

    if mine then
      list[#list + 1] = { role = one.role, n = tonumber(one.n) or 1, [field == "ranks" and "talents" or "glyphs"] = mine }
    end
  end

  table.sort(list, function(a, b) return a.n > b.n end)

  return list
end

function Api.Trees()
  return Shared("Trees", "ranks", function(ranks)
    -- all talents in one row there: tree by tree, and in each one row by row
    local parts, at = {}, 0

    for tab, tree in ipairs(BN.Talents.Trees()) do
      local digits = {}

      for place = 1, #tree do
        digits[place] = floor(tonumber(ranks[at + place]) or 0)
      end

      parts[tab], at = table.concat(digits), at + #tree
    end

    return at == #ranks and BN.Talents.Mend(table.concat(parts, "-")) or nil
  end)
end

function Api.GlyphSets()
  return Shared("GlyphSets", "spells", function(spells) return BN.Glyphs.Mend(spells) end)
end

-- the word there for a role of ours
function Api.Role(role)
  return (role == "tank" or role == "healer") and role or "dps"
end
