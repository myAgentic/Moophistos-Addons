-- The wishlist: which Echo tomes your characters still need. Most of it comes from builds. The one that a character follows in Bull Necessities by
-- Moophisto comes first, and with one of those the builds of others only count when you tick them. Another addon that many players have, see
-- TP.OTHER, has builds, too, and it keeps those of all your characters in one place. The Echo journal has others, but only shows them to the character that's logged in, so they are remembered here.
-- Everybody else brings in a build with a code from the Echo Builder. And single tomes can be added by hand. Every build says how many of its
-- tomes are known already.

local _, TP = ...

local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local Part, Call = TP.Part, TP.Call

local CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, DEATHKNIGHT = true, SHAMAN = true, MAGE = true,
  WARLOCK = true, DRUID = true }

-- Codes of builds

-- a name that fits into a line, without the signs that the game reads as colors
function TP.BuildName(name)
  name = strtrim((gsub(tostring(name or ""), "|", "")))

  if #name <= 32 then
    return name
  end

  -- not cut in the middle of a letter
  return (gsub(string.sub(name, 1, 32), "[\192-\255][\128-\191]*$", ""))
end

-- "death-knight" and "DEATHKNIGHT" are the same class
local function Class(text)
  local class = string.upper((gsub(text, "[^%a]", "")))

  return CLASSES[class] and class or nil
end

-- Reads a build from a text. It can be, or have in it:
--   "EBH1:200632.3.1,201262.3.1.1:MAGE:My build", the code that the Echo Builder on project-ebonhold.com and the Echo journal copy. Each
--     Echo has its number, quality and stacks, and a 1 after that means "not this one". The class can be empty, or missing.
--   "https://www.project-ebonhold.com/tools/echo-builder-v2?b=200632-201262.3!200044&c=death-knight", a link to that builder. The
--     Echoes after the "!" are the locked ones.
-- Returns { name, class, echoes = { number, ... } }, or nil if there is none in it.
function TP.ReadBuild(text)
  text = tostring(text or "")

  local build = { echoes = {} }
  local code = match(text, "[Ee][Bb][Hh]1:([^\r\n]+)")
  local query = not code and match(text, "echo%-builder[%w%-]*/?%?(%S+)")

  if code then
    local list, rest = match(code, "^([^:]*):?(.*)$")
    local class, name = match(rest, "^([^:]*):(.*)$")

    build.name, build.class = name or rest, Class(class or rest)

    for one in string.gmatch(list, "[^,]+") do
      local echo, _, _, no = match(one, "^%s*(%d+)%.?(%d*)%.?(%d*)%.?(%d*)%s*$")

      if echo and no ~= "1" then
        build.echoes[#build.echoes + 1] = tonumber(echo)
      end
    end
  elseif query then
    query = gsub(gsub(query, "#.*$", ""), "%%(%x%x)", function(sign) return string.char(tonumber(sign, 16)) end)

    for name, value in string.gmatch(query, "([^&=]+)=([^&]*)") do
      if name == "b" then
        for echo in string.gmatch(value, "([^%-!]+)") do
          build.echoes[#build.echoes + 1] = tonumber(match(echo, "^(%d+)%.?%d*$"))
        end
      elseif name == "c" then
        build.class = Class(value)
      end
    end
  end

  if #build.echoes == 0 then
    return nil
  end

  build.name = TP.BuildName(build.name)
  build.name = build.name ~= "" and build.name or "Echo Builder"

  return build
end

-- Tomes

-- The tome that unlocks exactly this Echo. The other qualities of an Echo have numbers of their own, and most Echoes need no tome.
local function TomeFor(echo)
  local source = Part("PerkDatabase")
  local entry = type(source) == "table" and source[tonumber(echo) or 0]

  return type(entry) == "table" and entry.isTome and TP.Tome(entry.requiredSpell) or nil
end

-- The tomes that a list of Echoes needs, each one once, as numbers of items. An Echo is a number, or { spellId, stacks, avoid }. class: who
-- wants them. Also returns item -> how many times the Echo is wanted.
local function TomesFor(echoes, class)
  local items, seen = {}, {}

  for _, one in ipairs(type(echoes) == "table" and echoes or {}) do
    local echo = one

    if type(one) == "table" then
      echo = not one.avoid and one.spellId or nil
    end

    local tome = TomeFor(echo)

    if tome and TP.Suits(tome, class) then
      items[#items + 1] = not seen[tome.item] and tome.item or nil
      seen[tome.item] = math.max(seen[tome.item] or 1, type(one) == "table" and tonumber(one.stacks) or 1)
    end
  end

  return items, seen
end

TP.TomesFor = TomesFor

-- what a build from a code would bring to a character: the tomes that are missing, and how many are known
function TP.BuildTomes(build, name)
  local person = TP.realm.people[name or TP.name] or TP.me
  local missing, known = {}, 0

  for _, item in ipairs(TomesFor(build.echoes, person.class)) do
    if TP.PersonKnows(person, item) then
      known = known + 1
    else
      missing[#missing + 1] = item
    end
  end

  return missing, known
end

-- does one of your characters know a tome? nil when that character hasn't been here with this panel yet
function TP.PersonKnows(person, item)
  if person == TP.me then
    return TP.Has(item)
  elseif not person.tomes or not next(person.tomes) then
    return nil
  end

  return person.tomes[item] and true or false
end

-- Where builds come from. Each of these calls add({ id, name, from, why, on: counts for the wishlist, order, items }). yours: you've put it here
-- yourself, so it counts next to any other one.

-- Bull Necessities by Moophisto: the build that each of your characters follows there, name -> { id, at, name, class, echoes }. sign: changes as soon as
-- you follow another one or change something in it.
local ASK = 1                           -- seconds between two times that it's asked
local followed, followedAt, sign = {}, -ASK, ""

local function Followed()
  if GetTime() - followedAt < ASK then
    return followed
  end

  local suite, names = _G.BullNecessities, {}
  local list = type(suite) == "table" and Call(suite.Builds) or nil

  followed, followedAt = {}, GetTime()

  for name, one in pairs(type(list) == "table" and list or {}) do
    if type(name) == "string" and type(one) == "table" and one.id and type(one.echoes) == "table" then
      local person = TP.realm.people[name]
      local id = tostring(one.id)

      followed[name] = one
      names[#names + 1] = format("%s:%s:%s:%s", name, id, tostring(one.at), tostring(one.name))

      -- a new one: from now on it's this one, so older ticks for the builds of others go
      if person and person.bull ~= id then
        person.bull = id

        for key in pairs(person.follow or {}) do
          if key == "hunt" or match(key, "^api:") or match(key, "^journal:") then
            person.follow[key] = nil
          end
        end
      end
    end
  end

  table.sort(names)
  sign = table.concat(names, " ")

  return followed
end

function TP.FollowedSign()
  Followed()

  return sign
end

local function FromSuite(name, class, add)
  local one, echoes = Followed()[name], {}

  if one then
    local title = TP.BuildName(one.name)

    for _, echo in ipairs(one.echoes) do
      if type(echo) == "table" and tonumber(echo[1]) then
        echoes[#echoes + 1] = { spellId = tonumber(echo[1]), stacks = tonumber(echo[2]) or 1 }
      end
    end

    add({ id = "bull:" .. tostring(one.id), name = title ~= "" and title or "Your build", from = "The build you follow", why = format("from the build you follow, %s", title), on = true,
      order = 0, items = TomesFor(echoes, class), bull = true, yours = true })
  end
end

-- The other addon: the build that a character aims for, that's its button Wish, the favorites for that class, and the Echoes that it hunts
local function FromOther(name, class, add)
  local api, db = _G[TP.OTHER], _G[TP.OTHER .. "DB"]
  local saved = type(db) == "table" and type(db.addons) == "table" and db.addons.EbonBuilds

  if type(api) ~= "table" or type(saved) ~= "table" then
    return
  end

  local mine = type(saved.characters) == "table" and saved.characters[name .. "-" .. GetRealmName()]
  local favorites = type(saved.account) == "table" and saved.account.favorites
  local aim = type(mine) == "table" and mine.targetBuild or nil

  local function Favorite(id, one)
    if type(one) == "table" and (id == aim or one.class == class) then
      local title = TP.BuildName(one.name)

      add({ id = "api:" .. tostring(id), name = title ~= "" and title or "A build", from = id == aim and "Your wish in another addon"
        or "A favorite in another addon", why = title ~= "" and format("from your build %s in another addon", title) or "from your build in another addon", on = id == aim, order = id == aim and 1 or 7,
        items = TomesFor(one.echoes, class) })
    end
  end

  favorites = type(favorites) == "table" and favorites or {}
  -- of two with the same name the first one stays
  Favorite(aim, aim and favorites[aim])

  for id, one in pairs(favorites) do
    if id ~= aim then
      Favorite(id, one)
    end
  end

  -- Each hunted Echo has the lowest quality that's good enough. The lowest one of those is the easiest to get.
  local catalog, source, echoes = type(api.EchoCatalog) == "table" and api.EchoCatalog, Part("PerkDatabase"), {}

  for key, least in pairs(type(mine) == "table" and type(mine.huntSelection) == "table" and mine.huntSelection or {}) do
    local members = catalog and Call(catalog.GroupMembers, key)
    local best, quality

    for _, echo in ipairs(type(members) == "table" and members or { key }) do
      local entry = type(source) == "table" and source[echo]
      local this = type(entry) == "table" and (tonumber(entry.quality) or 0)

      if this and this >= (tonumber(least) or 0) and (not best or this < quality) then
        best, quality = echo, this
      end
    end

    echoes[#echoes + 1] = best
  end

  add({ id = "hunt", name = "Echoes you hunt", from = "Wishes in another addon", why = "because you hunt it in another addon", on = true, order = 4,
    items = TomesFor(echoes, class) })
end

-- The wishlists in Ebonhold's own Echo journal. They are only there for the character that's logged in, so they get written down.
local function ReadJournal()
  local service = Part("PerkService")
  local slots = type(service) == "table" and Call(service.GetServerBuildSlots)
  local lit = type(service) == "table" and tonumber((Call(service.GetServerActiveDesign))) or 0

  if type(slots) ~= "table" then
    return
  end

  local list = {}

  for slot, design in pairs(slots) do
    -- a verified one isn't a wishlist, it's what you play
    if type(design) == "table" and not design.verified then
      list[#list + 1] = { slot = tonumber(slot) or 0, name = TP.BuildName(design.name), lit = slot == lit or nil,
        items = TomesFor(design.echoes, TP.me.class) }
    end
  end

  table.sort(list, function(a, b) return a.slot < b.slot end)
  TP.me.journal = list
end

local function FromJournal(person, add)
  local lit = false

  for _, one in ipairs(person.journal or {}) do
    lit = lit or one.lit
  end

  for _, one in ipairs(person.journal or {}) do
    local name = one.name ~= "" and one.name or "your wishlist"

    -- one of them can be lit up in the journal. When none is, all of them count.
    add({ id = "journal:" .. one.name, name = one.name ~= "" and one.name or "Wishlist", from = "In the Echo journal",
      why = format("from %s in the Echo journal", name), on = one.lit or not lit, order = one.lit and 3 or 6, items = one.items })
  end
end

local function FromYou(person, add)
  local own = {}

  for _, one in ipairs(person.imports or {}) do
    add({ id = "import:" .. one.name, name = one.name, from = "From a code", why = format("from the build %s", one.name), on = true, order = 2,
      items = one.items, import = true, yours = true })
  end

  for item in pairs(person.wished or {}) do
    own[#own + 1] = item
  end

  table.sort(own)
  add({ id = "own", name = "Added by you", from = "One by one", why = "added by you", on = true, order = 5, items = own, yours = true })
end

-- all builds of a character, with their progress
local function Builds(name, person)
  local list, names, follows = {}, {}, Followed()[name]

  local function Add(build)
    if #build.items == 0 and not build.bull or not build.yours and names[lower(build.name)] then
      return                            -- the other addon puts the build that you wish for into the journal, too
    end

    names[lower(build.name)] = true
    build.missing, build.known = {}, 0
    -- the build that you follow says what you want. Another one only counts next to it when you tick it.
    build.on = build.on and (build.yours or not follows)

    if person.follow and person.follow[build.id] ~= nil then
      build.on = person.follow[build.id]
    end

    for _, item in ipairs(build.items) do
      local knows = TP.PersonKnows(person, item)

      if knows then
        build.known = build.known + 1
      elseif not (person.unwished and person.unwished[item]) then
        build.missing[#build.missing + 1] = item
      end

      build.unsure = knows == nil
    end

    build.all = build.known + #build.missing

    if build.all > 0 or build.bull then
      list[#list + 1] = build
    end
  end

  FromSuite(name, person.class, Add)
  FromOther(name, person.class, Add)
  FromYou(person, Add)
  FromJournal(person, Add)

  table.sort(list, function(a, b)
    if a.order ~= b.order then
      return a.order < b.order
    end

    return a.name < b.name
  end)

  return list
end

-- One of your characters with everything that it wishes for: { name, class, me, builds, needs: item -> where the wish is from, known, all, unsure }
local function Read(name, person)
  local one = { name = name, class = person.class, me = person == TP.me, data = person, builds = Builds(name, person), needs = {}, known = 0,
    all = 0 }
  local seen = {}

  for _, build in ipairs(one.builds) do
    for _, item in ipairs(build.on and build.missing or {}) do
      one.needs[item] = one.needs[item] or build.why
    end

    for _, item in ipairs(build.on and build.items or {}) do
      local knows = TP.PersonKnows(person, item)

      if not seen[item] and (knows or one.needs[item]) then
        one.known, one.all = one.known + (knows and 1 or 0), one.all + 1
      end

      seen[item] = true
      one.unsure = one.unsure or knows == nil
    end
  end

  return one
end

-- Your characters on this realm that wish for something, the one that you're on first. The other addon can know some that have never been here
-- with this panel. Nobody can say then which tomes they know.
function TP.People()
  local list, seen = {}, {}

  ReadJournal()

  local function Add(name, person)
    local one = Read(name, person)

    seen[name] = true

    if one.me or #one.builds > 0 then
      list[#list + 1] = one
    end
  end

  for name, person in pairs(TP.realm.people) do
    Add(name, person)
  end

  local db = _G[TP.OTHER .. "DB"]
  local saved = type(db) == "table" and type(db.addons) == "table" and db.addons.EbonBuilds
  local realm, favorites = "-" .. GetRealmName(), type(saved) == "table" and type(saved.account) == "table" and saved.account.favorites

  for key, mine in pairs(type(saved) == "table" and type(saved.characters) == "table" and saved.characters or {}) do
    local name = type(key) == "string" and string.sub(key, -#realm) == realm and string.sub(key, 1, -#realm - 1)
    local aim = type(mine) == "table" and type(favorites) == "table" and favorites[mine.targetBuild or 0]

    if name and not seen[name] and type(aim) == "table" then
      Add(name, { class = aim.class })
    end
  end

  table.sort(list, function(a, b)
    if a.me ~= b.me then
      return a.me
    end

    return a.name < b.name
  end)

  return list
end

-- is this tome on the wishlist of the character that you're on?
local needs, neededAt, neededFor = {}, -9, nil

function TP.IsWished(item)
  if not TP.Tome(item) then
    return false
  elseif GetTime() - neededAt > 5 or neededFor ~= TP.FollowedSign() then
    ReadJournal()
    needs, neededAt, neededFor = Read(TP.name, TP.me).needs, GetTime(), TP.FollowedSign()
  end

  return needs[item] ~= nil
end

-- Which of your characters want this tome for one of their builds and don't know it yet: { { name, class, unsure, builds = names of those }, ... }, the one that you're on first. unsure: nobody has written
-- down yet what that one knows. The second return says whether any of your characters wants anything at all.
local wants, wantsAt, wantsFor = { of = {}, any = false }, -9, nil

function TP.NeededBy(item)
  if not TP.Tome(item) then
    return {}, false
  elseif GetTime() - wantsAt > 5 or wantsFor ~= TP.FollowedSign() then
    wants, wantsAt, wantsFor = { of = {}, any = false }, GetTime(), TP.FollowedSign()

    for _, one in ipairs(TP.People()) do
      for _, build in ipairs(one.builds) do
        wants.any = wants.any or build.on

        for _, tome in ipairs(build.on and build.missing or {}) do
          local list = wants.of[tome] or {}
          local last = list[#list]

          wants.of[tome] = list

          if not last or last.name ~= one.name then
            last = { name = one.name, class = one.class, unsure = build.unsure, builds = {} }
            list[#list + 1] = last
          end

          last.builds[#last.builds + 1] = build.id == "own" and "the wishlist" or build.name
        end
      end
    end
  end

  return wants.of[item] or {}, wants.any
end

-- Puts a tome on the wishlist of a character, or takes it off for good. name: nil for the one that you're on
function TP.Wish(item, on, name)
  local person = TP.realm.people[name or TP.name]

  if not person then
    return
  end

  person.wished, person.unwished = person.wished or {}, person.unwished or {}
  person.wished[item], person.unwished[item] = nil, not on or nil

  if not on and person == TP.me then
    TP.me.lasso[item] = nil
    TP.LassoPeer(item)
  elseif on and not Read(name or TP.name, person).needs[item] then
    person.wished[item] = true          -- no build asks for it
  end

  TP.Turn()
end

-- a tick for a build: does it count for the wishlist?
function TP.Follow(name, id, on)
  local person = TP.realm.people[name]

  if person then
    person.follow = person.follow or {}
    person.follow[id] = on
    TP.Turn()
  end
end

-- who can use a build: the character that you're on, or another one of yours if the build is for that class
function TP.Fitting(build)
  if not build.class or build.class == TP.me.class then
    return TP.name, true
  end

  local names = {}

  for name, person in pairs(TP.realm.people) do
    if person.class == build.class then
      names[#names + 1] = name
    end
  end

  table.sort(names)

  return names[1] or TP.name, names[1] ~= nil
end

-- keeps a build from a code
function TP.Import(build, name)
  local person = TP.realm.people[name] or TP.me
  local one = { name = build.name, class = build.class, items = TomesFor(build.echoes, person.class) }

  person.imports, person.unwished = person.imports or {}, person.unwished or {}

  for index = #person.imports, 1, -1 do
    if person.imports[index].name == build.name then
      table.remove(person.imports, index)
    end
  end

  for _, item in ipairs(one.items) do
    person.unwished[item] = nil
  end

  person.imports[#person.imports + 1] = one
  TP.Turn()

  return "import:" .. one.name
end

function TP.DropImport(name, id)
  local imports = TP.realm.people[name] and TP.realm.people[name].imports or {}

  for index = #imports, 1, -1 do
    if "import:" .. imports[index].name == id then
      table.remove(imports, index)
    end
  end

  TP.Turn()
end

-- how many of all the tomes for its class a character knows, and how many there are
function TP.Collected(one)
  local known, all = 0, 0

  for _, tome in ipairs(TP.Tomes()) do
    if TP.Suits(tome, one.class) then
      known, all = known + (TP.PersonKnows(one.data, tome.item) and 1 or 0), all + 1
    end
  end

  return known, all
end
