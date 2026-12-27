-- What other players have, as far as EbonAPI knows it. Its players tell each other their builds, and since version 3.3.0 their talents and glyphs,
-- too, through a hidden channel of its own. It keeps all of that, and hands it out at a door that's meant for other addons. So nothing is taken from
-- the channel itself, and without EbonAPI there's nothing here.

local _, BN = ...

local floor = math.floor
local byte, find, gmatch, match, sub = string.byte, string.find, string.gmatch, string.match, string.sub

local THEIRS = "EbonBuilds"             -- the part of it that has the builds
local FORMAT = "3"                      -- the only way of writing them that's read here
local FIRST = 200000                    -- the numbers of Echoes begin here
local SLICE = 40                        -- so many players are read at a time, so that nobody notices
local AGAIN = 300                       -- seconds until all are read again
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local Api = {}

BN.Api = Api

local builds = {}                       -- class -> { { by, slot, echoes = { { number, count }, ... }, locked = { number, ... } }, ... }
local job                               -- what is being read: { names, at, class, list }
local readAt = {}                       -- class -> when that was done last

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

local function Handle()
  local handle = BN.EbonHandle

  return type(handle) == "table" and type(handle.SharedNames) == "function" and type(handle.GetShared) == "function" and handle or nil
end

-- is there somebody to ask?
function Api.Ready()
  return Handle() ~= nil
end

local function ReadPlayer(text, class, list)
  local version, name, number, all = match(text, "^(%d+)|([^|]+)|(%d+)|(.*)$")

  if version ~= FORMAT or CLASSES[tonumber(number)] ~= class or name == BN.name then
    return
  end

  for one in gmatch(all, "[^;]+") do
    local slot, locked, echoes = match(one, "^(%d+),[^,]*,[^,]*,([^,]*),([^,]*)$")

    if slot and #echoes >= 5 and #echoes % 5 == 0 and #locked % 4 == 0 and #echoes <= 800 then
      local build, good = { by = name, slot = tonumber(slot), echoes = {}, locked = {} }, true

      for at = 1, #echoes, 5 do
        local id, count = Number(echoes, at), value[byte(echoes, at + 4) or 0]

        good = good and id and count and count > 0
        build.echoes[#build.echoes + 1] = { id, count }
      end

      for at = 1, #locked, 4 do
        build.locked[#build.locked + 1] = Number(locked, at)
      end

      if good then
        list[#list + 1] = build
      end
    end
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
    local text = name and find(name, "^p_") and BN.Call(handle.GetShared, handle, name, THEIRS)

    if type(text) == "string" and text ~= "" then
      ReadPlayer(text, job.class, job.list)
    end
  end

  job.at = job.at + SLICE

  if job.at > #job.names then
    builds[job.class], readAt[job.class], job = job.list, GetTime(), nil
    BN.Changed()
  else
    BN.After(0.05, Work)
  end
end

-- The builds of the other players of a class. They are read a few at a time, so the first answer is an empty list, and the pages hear of it when it's
-- complete. The second value: is it still being read?
function Api.Builds(class)
  local handle = Handle()

  if handle and not job and (not readAt[class] or GetTime() - readAt[class] > AGAIN) then
    local names = BN.Call(handle.SharedNames, handle, THEIRS)

    readAt[class] = GetTime()

    if type(names) == "table" and names[1] then
      job = { names = names, at = 1, class = class, list = {} }
      BN.After(0.05, Work)
    end
  end

  return builds[class] or {}, job ~= nil and job.class == class
end

-- Talents and glyphs, only for your own class, and only while its part EbonSpecs is switched on: { { role = "tank"/"healer"/"dps", n = players with
-- exactly these, talents = text or glyphs = { six spells } }, ... }, the most used first
local function Shared(what, field, turn)
  local theirs, list = _G.EbonAPI, {}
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
