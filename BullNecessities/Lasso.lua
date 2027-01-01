-- The Echo Lasso: pick any Echo that you're after, and it's caught as soon as it comes up. (A player's wish, December 31, 2026: hunting for one single Echo has to be easier than a whole build.) It works with a build that
-- you follow, and without one.
--
-- What's on the rope comes before everything else. On the way up it's taken at once, whoever picks the others, and rerolls go for it. With "Throw it" orbs hunt for it: one stack that you can do without goes away, and then
-- every orb brings three new cards, until one of those on the rope lies there. Swap.lua does that, the same way as it draws for better ones. No orb goes without a question first.

local _, BN = ...

local Echoes, Swap, Grades = BN.Echoes, BN.Swap, BN.Grades
local format, max, min = string.format, math.max, math.min
local concat, insert, remove, sort = table.concat, table.insert, table.remove, table.sort

local MOST = 5                          -- so many different ones fit onto the rope

local Lasso = {}

BN.Lasso = Lasso
Lasso.MOST = MOST

local goes                              -- the stack that you've picked to go first: the number of its spell
local last                              -- how the last throw has ended: { text, good, at }
local had                               -- what was there at the last look: { all = stacks, [group] = those that count }

-- The rope: { { g = group, n = how many of it you want in a life, q = the least quality }, ... }
local function Rope()
  return BN.Under(BN.me, "rope")
end

Lasso.List = Rope

function Lasso.At(group)
  for index, one in ipairs(Rope()) do
    if one.g == group then
      return index
    end
  end
end

-- the ones that this class has, and how many of each you have in a quality that's good enough
local function Have(one, mine)
  return Echoes.Echo(one.g) and Echoes.Have(mine or Echoes.Mine(), one) or 0
end

Lasso.Have = Have

-- quality: the least one. Returns false when the rope is full.
function Lasso.Put(group, quality)
  local rope, echo = Rope(), Echoes.Echo(group)

  if not echo or Lasso.At(group) then
    return echo ~= nil
  elseif #rope >= MOST then
    BN.Say("There are %d on the rope, and more don't fit. Take one off first.", MOST)
    return false
  end

  local one = { g = group, q = quality or 0 }

  -- the next one of it
  one.n = min(echo.stacks, Have(one) + 1)
  rope[#rope + 1] = one
  BN.Changed()

  return true
end

function Lasso.Off(group)
  local at = Lasso.At(group)

  if at then
    remove(Rope(), at)
    BN.Changed()
  end
end

-- the one whose name begins with these letters, or has them somewhere. nil when there are none, or no letters.
function Lasso.Named(words)
  local best

  words = string.lower(strtrim(words or ""))

  for _, echo in ipairs(words ~= "" and Echoes.All().list or {}) do
    local at = string.find(string.lower(echo.name), words, 1, true)

    if at == 1 then
      return echo.group
    end

    best = best or at and echo.group
  end

  return best
end

-- more: 1 or -1
function Lasso.Many(group, more)
  local one, echo = Rope()[Lasso.At(group) or 0], Echoes.Echo(group)

  if one and echo then
    one.n = max(1, min(echo.stacks, one.n + more))
    BN.Changed()
  end
end

function Lasso.Least(group, quality)
  local one = Rope()[Lasso.At(group) or 0]

  if one then
    one.q = quality
    BN.Changed()
  end
end

-- does a card with this Echo belong into the loop? mine: what you have.
function Lasso.Wants(group, quality, mine)
  for _, one in ipairs(group and Rope() or {}) do
    if one.g == group then
      return quality >= (one.q or 0) and Have(one, mine) < one.n
    end
  end

  return false
end

-- Is one of this Echo in this quality what the rope is for? Then it stays, also when it isn't in the build. (A player's report, January 1, 2027: the rare that the rope had caught was forgotten again by the next swap.)
function Lasso.Holds(group, quality)
  local one = Rope()[Lasso.At(group) or 0]

  return one ~= nil and quality >= (one.q or 0)
end

-- how many of it are still to come, and from which quality on. 0 when it isn't on the rope, or can't come.
function Lasso.Short(group, mine)
  local one = Rope()[Lasso.At(group) or 0]

  return one and not Lasso.Why(one) and max(0, one.n - Have(one, mine)) or 0, one and one.q or 0
end

-- why one of them can't come right now, or nil
function Lasso.Why(one)
  local echo = Echoes.Echo(one.g)

  if not echo then
    return "another class has this one"
  elseif not Echoes.Unlocked(echo) then
    return "needs a tome that you haven't learned"
  elseif echo.level > (UnitLevel("player") or 1) then
    return BN.Speak("comes from level %d on", echo.level)
  end

  for _, gone in ipairs(BN.Lives.Banished()) do
    if Echoes.Group(gone.id) == one.g then
      return "banished in this life"
    end
  end
end

-- those that are still wanted and can come, and how many catches that would be
function Lasso.Open(mine)
  local list, count = {}, 0

  mine = mine or Echoes.Mine()

  for _, one in ipairs(Rope()) do
    local short = one.n - Have(one, mine)

    if short > 0 and not Lasso.Why(one) then
      list[#list + 1], count = one, count + short
    end
  end

  return list, count
end

-- How many of all that's on the rope are there. It only grows with a catch.
function Lasso.Caught()
  local mine, count = Echoes.Mine(), 0

  for _, one in ipairs(Rope()) do
    count = count + min(one.n, Have(one, mine))
  end

  return count
end

-- is it taken by itself when it comes up? Not while you make your own build: there nothing is.
function Lasso.Takes()
  return BN.opt.lassotake and Rope()[1] ~= nil and not BN.MyOwn.On() and Lasso.Open()[1] ~= nil
end

local blank

-- a build that wants nothing, for whoever doesn't follow one
function Lasso.Blank()
  if not blank or blank.class ~= BN.class then
    blank = { id = 0, name = "Echo Lasso", class = BN.class, echoes = {}, never = {}, stats = {} }
  end

  return blank
end

-- "Swift Step and 2 more"
function Lasso.Names(most)
  local names, open = {}, Lasso.Open()

  for index, one in ipairs(open) do
    names[index] = Echoes.Echo(one.g).name
  end

  return #names > most and BN.Speak("%s and %d more", concat(names, ", ", 1, most), #names - most) or concat(names, ", ")
end

-- What could go for it: each stack that you have, the one that's missed least first. That's the poorest quality, and then what it's worth for the role. { { id, group, name, quality, count, listed = it's in your build, kept = you want to keep it }, ... }
function Lasso.Spare()
  local build, mine, list = BN.Build(), Echoes.Mine(), {}
  local judge = build or Lasso.Blank()

  for group, have in pairs(mine) do
    local echo = Echoes.Echo(group)
    local listed, kept = build and BN.HasEcho(build, group) and true or false, BN.Under(BN.me, "kept")[group] or false

    for id in pairs(not Lasso.At(group) and have.ids or {}) do
      local free = Echoes.Free(have, id)

      if free > 0 then
        list[#list + 1] = { id = id, group = group, name = echo and echo.name or GetSpellInfo(id) or "?", quality = Echoes.Quality(id), count = free, listed = listed, kept = kept, points = Echoes.Worth(id, judge) + Echoes.Quality(id) * 100 +
          (listed and 10000 or 0) + (kept and 20000 or 0) }
      end
    end
  end

  sort(list, function(a, b)
    if a.points ~= b.points then
      return a.points < b.points
    end

    return a.id < b.id
  end)

  return list
end

-- the one that you've picked goes first
function Lasso.Give(id)
  goes = id
  BN.Changed()
end

-- So many stacks go, one entry for each. What's in your build or what you want to keep only goes when you've picked it yourself.
function Lasso.Goes(count)
  local list, spare = {}, Lasso.Spare()

  for _, one in ipairs(spare) do
    if one.id == goes then
      insert(list, { id = one.id, group = one.group, name = one.name, quality = one.quality, hand = true })
    end
  end

  for _, one in ipairs(spare) do
    for _ = 1, one.count - (one.id == goes and 1 or 0) do
      if #list < count and not one.listed and not one.kept then
        insert(list, { id = one.id, group = one.group, name = one.name, quality = one.quality })
      end
    end
  end

  return list
end

-- so many orbs may go for one throw
function Lasso.Limit()
  return max(1, min(BN.opt.lassoorbs, Swap.Left()))
end

-- why there's nothing to throw it at, or nil
function Lasso.Idle()
  local open = Lasso.Open()

  if not Rope()[1] then
    return "Pick an Echo first."
  elseif not open[1] then
    local why

    for _, one in ipairs(Rope()) do
      why = why or Have(one) < one.n and Lasso.Why(one)
    end

    return why and BN.Speak("Not yet: %s.", BN.Tongue(why)) or "You have all of it."
  elseif BN.MyOwn.On() then
    return "Not while you make your own build."
  elseif BN.Rival("echoes") then
    return BN.RivalWhy()
  elseif Swap.Left() < 1 then
    return Echoes.Orbs() > 0 and BN.Speak("The last %s stay.", BN.Tongue(BN.Plural(Echoes.Orbs(), "orb"))) or "You have no orbs left."
  elseif Echoes.Choice() then
    return "First make the choice that's on the table."
  elseif not Lasso.Goes(1)[1] then
    return "Pick one that goes for it."
  end
end

-- how likely it is that one draw brings one of them, from 0 to 1, or nil when nobody knows
function Lasso.Chance()
  return Grades.Odds(Lasso.Open())
end

function Lasso.On()
  local run = Swap.State()

  return run ~= nil and run.hunt ~= nil and run.hunt.rope == true
end

function Lasso.Throw()
  local why, _, count = Lasso.Idle(), Lasso.Open()

  if why then
    BN.Say(why)
    return false
  end

  last = nil

  return Swap.Hunt(Lasso.Goes(min(count, Lasso.Limit())), Lasso.Limit(), false, true)
end

-- how it has ended, for the window
function Lasso.Last(text, good)
  if text then
    last = { text = text, good = good, at = GetTime() }
    BN.Changed()
  end

  return last
end

-- A catch, whoever has made it: he's happy, and a small popup says how far it is. What comes with a login or a new life isn't one.
local function Look()
  local mine, all = Echoes.Mine()
  local now = { all = all }
  local close = had and math.abs(all - had.all) <= 3

  for _, one in ipairs(Rope()) do
    local count, echo = Have(one, mine), Echoes.Echo(one.g)

    now[one.g] = count

    if close and had[one.g] and count > had[one.g] and count <= one.n then
      -- one that's in your build has its popup already
      if not BN.Build() or not BN.HasEcho(BN.Build(), one.g) then
        BN.Got.Caught(echo.ids[mine[one.g].best], echo.name, mine[one.g].best, count, one.n)
      end

      BN.Cheer()
    end
  end

  had = now
end

BN.Start(function()
  BN.Every(0.5, Look)
end)
