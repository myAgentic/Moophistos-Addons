-- Echoes for the next life. Ebonhold has up to six places that keep an Echo when a life ends: one from the start, and one more for each milestone of Soul Ashes. This fills them with what counts
-- most for the build that you follow: first those that its player keeps, too, then those that most players of the class keep, and when you have none of them the best of the rest. As soon as a more
-- important one is there it takes the place of a less important one. What you've locked yourself is never touched without a question.

local _, BN = ...

local Echoes = BN.Echoes
local format, match = string.format, string.match

local EVERY = 2                         -- seconds between two looks
local CALM = 4                          -- so long nothing about your Echoes has changed before it locks something
local LATE = 8                          -- seconds, and an answer of the server is taken for lost
local ASK = 0.6                         -- after so long it asks for the new list, like Ebonhold's own window does
local ENOUGH = 2                        -- so often nothing came of it, and it isn't tried again until the next login
local FEW = 0.12                        -- what fewer players of a class lock isn't usual
local MOST = 6                          -- so many places there can be

local Locks = {}

BN.Locks = Locks

local usual = {}                        -- class -> { group -> the share of its players who lock it }
local work                              -- what the server hasn't answered yet: { id, group, name, main, at, out = it's being unlocked, put = what gets its place }
local noes = {}                         -- number of a spell -> how often nothing came of it
local settled = {}                      -- pairs that you've said no to, or that have changed places already
local face, calmAt = "", 0              -- what you had at the last look, and since when that's so

-- What you have: the copies that aren't locked, id -> { id, group, quality, count }, those that are { { id, group, quality }, ... }, how many places there are, and all of it as a text
local function Read()
  local service = BN.Part("PerkService")
  local free, kept, sum, count = {}, {}, 0, 0

  if type(service) ~= "table" or not service.LockPerk then
    return free, kept, 0, ""
  end

  local granted, locked = BN.Call(service.GetGrantedPerks), BN.Call(service.GetLockedPerks)

  for _, list in pairs(type(granted) == "table" and granted or {}) do
    for _, one in ipairs(list) do
      local id, group = one.spellId, Echoes.Group(one.spellId)

      if group then
        free[id] = free[id] or { id = id, group = group, quality = one.quality or Echoes.Quality(id), count = 0 }
        free[id].count = free[id].count + (one.stack or 1)
        sum, count = sum + id * (one.stack or 1), count + (one.stack or 1)
      end
    end
  end

  for _, one in ipairs(type(locked) == "table" and locked or {}) do
    local group = Echoes.Group(one.spellId)

    if group then
      kept[#kept + 1] = { id = one.spellId, group = group, quality = one.quality or Echoes.Quality(one.spellId) }
      sum = sum + one.spellId * 131
    end
  end

  return free, kept, tonumber(BN.Call(service.GetMaximumPermanentEchoes)) or 0, format("%d:%d:%.0f", count, #kept, sum)
end

local function Name(id, group)
  local echo = Echoes.Echo(group)

  return echo and echo.name or GetSpellInfo(id) or "?"
end

-- What players of a class lock: group -> the share of them who do, from 0 to 1. Those are the builds that came with this addon.
function Locks.Usual(class)
  if not usual[class] then
    local count, of = {}, 0

    for _, text in ipairs(BN.PLAYERS and BN.PLAYERS[class] or {}) do
      local locked = match(text, "|([^|]*)$") or ""

      of = of + (locked ~= "" and 1 or 0)

      for at = 1, #locked, 4 do
        local group = Echoes.Group(BN.Api.Number(locked, at) or 0)

        if group then
          count[group] = (count[group] or 0) + 1
        end
      end
    end

    for group, number in pairs(count) do
      count[group] = number / of
    end

    -- while the game's own addon isn't there it would stay empty for good
    if of > 0 and not next(count) then
      return count
    end

    usual[class] = count
  end

  return usual[class]
end

-- The Echoes of a build in the order in which they're worth a place: { { group, quality = the least that the build wants, main = one of the important ones }, ... }, and the same by their group.
-- With a mark in the build itself (wish.k) only those are the important ones.
function Locks.Order(build)
  local shares, marked = Locks.Usual(build.class), false
  local list, by = {}, {}

  for _, wish in ipairs(build.echoes) do
    marked = marked or wish.k or false
  end

  for place, wish in ipairs(build.echoes) do
    local share = shares[wish.g] or 0

    if Echoes.Echo(wish.g, build.class) and not by[wish.g] then
      local one = { group = wish.g, quality = wish.q or 0, main = wish.k or not marked and share >= FEW or false, points = (wish.k and 10000 or 0) + (share >= FEW and 1000 + share * 1000 or 0) - place }

      list[#list + 1], by[wish.g] = one, one
    end
  end

  table.sort(list, function(a, b) return a.points > b.points end)

  for index, one in ipairs(list) do
    one.rank, one.main = index, one.main and index <= MOST
  end

  return list, by
end

-- What to do next for a build: { act = "lock" or "swap", id, group, name, main, out = the one that has to go first }, or nil
function Locks.Next(build)
  local free, kept, places = Read()
  local _, by = Locks.Order(build)
  local has, best = {}, nil

  if places == 0 then
    return nil
  end

  for _, one in ipairs(kept) do
    has[one.group] = true
  end

  for id, one in pairs(free) do
    local wish = by[one.group]

    if wish and one.quality >= wish.quality and not has[one.group] and (noes[id] or 0) < ENOUGH then
      if not best or wish.rank < best.rank or wish.rank == best.rank and one.quality > best.quality then
        best = { act = "lock", id = id, group = one.group, quality = one.quality, name = Name(id, one.group), rank = wish.rank, main = wish.main }
      end
    end
  end

  if not best or #kept < places then
    return best
  elseif not best.main then
    return nil
  end

  -- all places are taken: one of the important ones gets the place of one that isn't
  for _, one in ipairs(kept) do
    local wish = by[one.group]
    local rank = wish and wish.rank or 999

    if not (wish and wish.main) and (not best.out or rank > best.out.rank) and not settled[one.group .. ">" .. best.group] then
      best.act, best.out = "swap", { id = one.id, group = one.group, name = Name(one.id, one.group), rank = rank, mine = BN.Under(BN.me, "locks")[one.group], wanted = wish ~= nil }
    end
  end

  return best.act == "swap" and best or nil
end

-- For the pages: how many are locked, how many places there are, group -> number of the locked spell, and group -> true for the ones that you have and that aren't locked
function Locks.State()
  local free, kept, places = Read()
  local locked, loose = {}, {}

  for _, one in ipairs(kept) do
    locked[one.group] = one.id
  end

  for _, one in pairs(free) do
    loose[one.group] = true
  end

  return #kept, places, locked, loose
end

-- Doing it

local function Send(what, id)
  BN.Call(BN.Part("PerkService", what), id, 1)
  BN.After(ASK, function() BN.Call(BN.Part("PerkService", "RequestGrantedPerks")) end)
end

local function Put(one)
  work = { id = one.id, group = one.group, name = one.name, main = one.main, at = GetTime() }
  Send("LockPerk", one.id)
end

local function Out(one, put)
  work = { id = one.id, group = one.group, name = one.name, at = GetTime(), out = true, put = put }
  Send("UnlockPerk", one.id)
end

-- what's known about Echoes that lose their place: does the server leave them in this life? Nobody has written that down, so it's seen the first time.
local function Fate(name)
  return BN.db.unlock == "back" and BN.Speak("%s stays with you in this life.", name) or BN.db.unlock == "gone" and BN.Speak("%s is gone then, in this life, too.", name) or
    BN.Speak("I haven't seen yet whether %s stays with you in this life after that, or is gone.", name)
end

-- is this a good moment? Never while a choice lies on the table, while orbs are being spent, in a fight, or on the way.
local function Calm()
  return not (UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or BN.Traveling() or Echoes.Choice() or BN.Swap.On() or BN.Grades.On() or BN.Call(BN.Part("OrbService", "IsOfferPending")) or BN.UI.Asking())
end

local function Trade(step)
  local pair = step.out.group .. ">" .. step.group

  -- each pair changes places once, so that this can never go in circles
  settled[pair] = true

  if step.out.mine and BN.db.unlock == "back" then
    return Out(step.out, step)
  end

  BN.UI.Ask({ "keepecho", "Keep another Echo?", offer = true }, BN.Speak("%s is one of the important Echoes of your build, but all of your places are taken. Shall it get the place of %s, so that it comes along into your next life?",
    step.name, step.out.name) .. (step.out.wanted and "" or " " .. BN.Speak("Your build doesn't want %s.", step.out.name)) .. "\n\n" .. Fate(step.out.name), "Yes, swap them", function()
    Out(step.out, step)
  end, "No")
end

local function Look()
  local free, kept, places, now = Read()

  if now ~= face then
    face, calmAt = now, GetTime()
  end

  if work then
    local locked = false

    for _, one in ipairs(kept) do
      locked = locked or one.id == work.id
    end

    if work.out and not locked then
      local put = work.put

      BN.db.unlock = free[work.id] and "back" or "gone"
      BN.Under(BN.me, "locks")[work.group] = nil

      if not put then
        BN.Say(BN.Speak("%s isn't locked any more.", work.name))
      end

      work = nil

      if put then
        Put(put)
      end

      BN.Changed()
    elseif not work.out and locked then
      BN.Under(BN.me, "locks")[work.group] = true
      BN.Say(BN.Speak("%s is locked, so it comes along into your next life. That's %d of %d.", Echoes.Color(work.name, Echoes.Quality(work.id)), #kept, places))
      work = nil
      BN.Changed()
    elseif GetTime() - work.at > LATE then
      noes[work.id], work = (noes[work.id] or 0) + 1, nil
    end

    return
  end

  if not BN.opt.locks or places == 0 or GetTime() - calmAt < CALM or not BN.Build() or not Calm() then
    return
  end

  local step = Locks.Next(BN.Build())

  -- while you make your own build only what you've marked with the padlock yourself is locked for you
  if step and BN.MyOwn.On() then
    local wish = BN.Build().echoes[BN.HasEcho(BN.Build(), step.group) or 0]

    if not wish or not wish.k then
      return
    end
  end

  if step and step.act == "swap" then
    Trade(step)
  elseif step then
    Put(step)
  end
end

-- By hand: locks the best copy of an Echo that you have, or takes the lock away again
function Locks.Set(group, on)
  local free, kept, places = Read()

  if work or places == 0 then
    return
  elseif not on then
    for _, one in ipairs(kept) do
      if one.group == group then
        local name = Name(one.id, group)

        BN.UI.Ask("Unlock it?", BN.Speak("%s doesn't come along into your next life then.", name) .. "\n\n" .. Fate(name), "Unlock it", function()
          -- so that the tick doesn't lock it again right away
          noes[one.id] = ENOUGH
          Out({ id = one.id, group = group, name = name })
        end, "Keep it", true)

        return
      end
    end

    return
  elseif #kept >= places then
    BN.Say(BN.Speak("All of your %d places are taken. Unlock one first, or reach the next milestone of Soul Ashes.", places))
    return
  end

  local best

  for _, one in pairs(free) do
    if one.group == group and (not best or one.quality > best.quality) then
      best = one
    end
  end

  if best then
    noes[best.id] = nil
    Put({ id = best.id, group = group, name = Name(best.id, group) })
  end
end

function Locks.Busy()
  return work ~= nil
end

BN.Start(function()
  BN.Every(EVERY, Look)
end)
