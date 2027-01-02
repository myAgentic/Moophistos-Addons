-- Settings for all characters (a player's wish, January 1, 2027). What somebody sets counts for every character of the account, and a character can have its own. What really belongs to one, like bags,
-- builds, a wishlist or how far it is, isn't in here at all. The Tradesman Panel has the same file.
--
-- A group is a part of the settings that goes together: { key, title, tip, lists = { names }, options = true: the settings themselves, realm = true: one for each realm up to version 1.6.8,
-- own = true: each character has its own until somebody says otherwise, care = true: what's on these lists sells, deletes or takes apart, so a character without any never gets some by the update,
-- home = function(person, make) where a character has its own, when that isn't the character itself, make = false: only look }.
--
-- What's saved: store.since, store.all[name] = the list for all. person.same[key] = "me" or "all", realm.same[key] = true: this realm has its own. had[key] = true: there's one of its own that waits.
-- Nothing is ever thrown away: what a character had for itself stays with it, and it's there again when it goes back to its own.

local _, A = ...

local ipairs, next, pairs, type = ipairs, next, pairs, type
local sort = table.sort

local Same = { groups = {} }

A.Same = Same
A.lists = {}                            -- the lists that count right now: name -> table

local by = {}
local db, store, person, realm          -- realm: nil in an addon whose characters aren't sorted by it
local account = {}                      -- settings that always count for the whole account, like what one has agreed to
local people, realms                    -- { all characters }, { { table, its characters }, ... }

local function Under(parent, name)
  if type(parent[name]) ~= "table" then
    parent[name] = {}
  end

  return parent[name]
end

local function Copy(source)
  if type(source) ~= "table" then
    return source
  end

  local copy = {}

  for key, value in pairs(source) do
    copy[key] = Copy(value)
  end

  return copy
end

local function Equal(one, other)
  if type(one) ~= "table" or type(other) ~= "table" then
    return one == other
  end

  for key, value in pairs(one) do
    if not Equal(value, other[key]) then
      return false
    end
  end

  for key in pairs(other) do
    if one[key] == nil then
      return false
    end
  end

  return true
end

-- how many things are in there, also inside of what's in there
local function Size(list)
  local count = 0

  for _, value in pairs(list) do
    count = count + (type(value) == "table" and Size(value) or 1)
  end

  return count
end

function Same.Group(group)
  Same.groups[#Same.groups + 1] = group
  by[group.key] = group
end

-- names of settings that can't be different for a character
function Same.Account(names)
  for _, name in ipairs(names) do
    account[name] = true
  end
end

-- where a character has lists of its own, or nil when it has none yet and make isn't set
local function Home(group, one, make)
  if group.home then
    return group.home(one, make)
  elseif not group.realm then
    return one
  end

  return make and Under(one, "own") or type(one.own) == "table" and one.own or nil
end

local function Flag(one, key)
  return type(one) == "table" and type(one.same) == "table" and one.same[key] or nil
end

local function SetFlag(one, key, value)
  if value ~= nil or type(one.same) == "table" then
    Under(one, "same")[key] = value
  end
end

local function Had(one, key)
  return type(one.had) == "table" and one.had[key] or nil
end

-- "all", "realm" or "me"
function Same.Level(key)
  local group, flag = by[key], Flag(person, key)

  if not group then
    return "all"                        -- the Dungeon Lockout Countdown has this file, but no groups
  elseif flag == "me" or group.own and flag ~= "all" then
    return "me"
  end

  return group.realm and realm and Flag(realm, key) and "realm" or "all"
end

-- does this realm count as one of its own anywhere? As long as somebody only plays on one, nobody has to read about that.
function Same.Realms()
  local count = 0

  for _, one in ipairs(realms or {}) do
    count = count + (next(one[2]) and 1 or 0)
  end

  return count > 1
end

-- has somebody chosen "all" for a group that each character has for itself otherwise?
function Same.Shared(key)
  return store.shared and store.shared[key] and true or false
end

-- the place for the lists of a group on a level
local function Place(group, level)
  return level == "me" and Home(group, person, true) or level == "realm" and realm or store.all
end

local function Point(group)
  local place = Place(group, Same.Level(group.key))

  for _, name in ipairs(group.lists or {}) do
    A.lists[name] = Under(place, name)
  end
end

-- what stands on the lists of a group in one place: a copy, and how much that is
local function Pack(group, place)
  local pack = {}

  for _, name in ipairs(group.lists) do
    pack[name] = type(place) == "table" and type(place[name]) == "table" and Copy(place[name]) or {}
  end

  return pack, Size(pack)
end

local function Unpack(group, pack, place)
  for _, name in ipairs(group.lists) do
    place[name] = Copy(pack[name])
  end
end

-- The first login with this. Whatever most of them have counts for all, and who has something else keeps exactly that. An empty list takes what the others have, but not one that sells or deletes.
local function Move(group)
  local found, kinds = {}, {}

  for _, one in ipairs(group.realm and realms or people) do
    local holder = group.realm and one[1] or one

    -- a realm without anybody has only just been made
    if not group.realm or next(one[2]) then
      local pack, size = Pack(group, group.realm and holder or Home(group, holder))

      found[#found + 1] = { holder = holder, pack = pack, size = size }
    end
  end

  for _, one in ipairs(found) do
    if one.size > 0 then
      local kind

      for _, other in ipairs(kinds) do
        if Equal(other.pack, one.pack) then
          kind = other
        end
      end

      if kind then
        kind.count = kind.count + 1
      else
        kinds[#kinds + 1] = { pack = one.pack, size = one.size, count = 1, at = #kinds }
      end
    end
  end

  sort(kinds, function(one, other)
    if one.count ~= other.count then
      return one.count > other.count
    elseif one.size ~= other.size then
      return one.size > other.size
    end

    return one.at < other.at
  end)

  local most = kinds[1]

  if not most then
    return
  end

  Unpack(group, most.pack, store.all)

  for _, one in ipairs(found) do
    if not Equal(one.pack, most.pack) and (one.size > 0 or group.care) then
      SetFlag(one.holder, group.key, group.realm and true or "me")
      Under(one.holder, "had")[group.key] = true
    end
  end
end

-- what: { db, me = the table of this character, new = it has just been made, people = { all characters, this one too }, realm, realms }. Comes right after the login, before anything reads a setting.
-- Returns the settings that count.
function Same.Open(what)
  db, person, realm, people, realms = what.db, what.me, what.realm, what.people, what.realms
  store = Under(db, "same")
  Under(store, "all")

  if not store.since then
    -- who has only just come has nothing that could be lost
    if what.new then
      local others = {}

      for _, one in ipairs(people) do
        others[#others + 1] = one ~= person and one or nil
      end

      people = others
    end

    for _, group in ipairs(Same.groups) do
      if group.lists and not group.own then
        Move(group)
      end
    end

    people = what.people
    store.since = 1
  end

  for _, group in ipairs(Same.groups) do
    -- a new character gets what's there for all, and everybody else keeps his own until he says so
    if group.own and what.new and Flag(person, group.key) == nil and Same.Shared(group.key) then
      SetFlag(person, group.key, "all")
    end

    if group.lists then
      Point(group)
    end
  end

  return Same.Options()
end

-- the settings themselves
function Same.Options()
  local all = Under(db, "options")

  if Same.Level("options") ~= "me" then
    return all
  end

  local own = Under(person, "options")

  for name in pairs(account) do
    own[name] = all[name]
  end

  return own
end

-- at the logout: what counts for the whole account goes back to where all of them have it
function Same.Close()
  if db and Same.Level("options") == "me" then
    for name in pairs(account) do
      db.options[name] = A.opt[name]
    end
  end
end

-- Would other settings count after this choice? Then the interface has to be loaded again, because many of them are only looked at once.
function Same.Again(key, level)
  if not by[key].options or level == Same.Level(key) or type(person.options) ~= "table" then
    return false
  elseif level == "me" and not Had(person, key) then
    return false
  end

  for name, value in pairs(person.options) do
    if not account[name] and not Equal(value, db.options[name]) then
      return true
    end
  end

  for name in pairs(db.options) do
    if not account[name] and person.options[name] == nil then
      return true
    end
  end

  return false
end

-- Another choice for a group. Whoever calls it has asked Same.Again before.
function Same.Set(key, level)
  local group, before = by[key], Same.Level(key)

  if level == before then
    return
  elseif group.options then
    Same.Close()

    if level == "me" and not (Had(person, key) and type(person.options) == "table") then
      person.options = Copy(db.options)
    end

    Under(person, "had")[key] = true
    SetFlag(person, key, level == "me" and "me" or nil)
    A.opt = Same.Options()

    return
  end

  local pack = Pack(group, Place(group, before))

  if level == "me" then
    if not Had(person, key) then
      Unpack(group, pack, Home(group, person, true))
      Under(person, "had")[key] = true
    end

    SetFlag(person, key, "me")
  else
    if group.own and not Same.Shared(key) then
      -- the first one that wants it: what it has is what all others can have
      Unpack(group, pack, store.all)
      Under(store, "shared")[key] = true
    end

    if before == "me" then
      Under(person, "had")[key] = true
    end

    SetFlag(person, key, group.own and "all" or nil)

    if group.realm and realm then
      if level == "realm" and not Flag(realm, key) then
        if not Had(realm, key) then
          Unpack(group, pack, realm)
          Under(realm, "had")[key] = true
        end

        SetFlag(realm, key, true)
      elseif level == "all" then
        SetFlag(realm, key, nil)
      end
    end
  end

  Point(group)
end

-- What this character has counts for all of them from now on. What the others had for themselves stays with them, in case that they want it back.
function Same.Push()
  Same.Close()

  for _, group in ipairs(Same.groups) do
    local level = Same.Level(group.key)

    -- those that each one has for itself anyway aren't meant
    if not group.own then
      if group.options then
        if level == "me" then
          db.options = Copy(person.options)
        end
      elseif level ~= "all" then
        Unpack(group, (Pack(group, Place(group, level))), store.all)
      end

      for _, one in ipairs(people) do
        SetFlag(one, group.key, nil)
      end

      for _, one in ipairs(group.realm and realms or {}) do
        SetFlag(one[1], group.key, nil)
      end

      if group.lists then
        Point(group)
      end
    end
  end

  A.opt = db.options
end

-- the groups that this character has for itself although most of them are for all: { group, ... }
function Same.Apart()
  local list = {}

  for _, group in ipairs(Same.groups) do
    if not group.own and Same.Level(group.key) ~= "all" then
      list[#list + 1] = group
    end
  end

  return list
end
