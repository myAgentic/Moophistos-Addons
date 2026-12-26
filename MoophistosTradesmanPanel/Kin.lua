-- Which characters belong to one and the same player, because reviews on the DP market count for all of them. Nobody can see that from outside, so
-- each character says which others are its own, once you've agreed to the terms. Only who trades is asked. In the hidden channel the server says
-- who is talking, see Channel.lua:
--   mine;<name>,<name>,...;?                 the one who talks has these characters, too
--   theirs;<player>;<name>,<name>,...;?      somebody has heard that from this player himself
-- What isn't from the player himself only counts when two others tell the same. And a good name can't be borrowed: that two characters belong
-- together is only sure when both of them have said it.

local _, TP = ...

local min, random = math.min, math.random
local format, gmatch, match = string.format, string.gmatch, string.match

local Channel = TP.Channel
local OLD = 180 * 86400                 -- seconds that it's kept after a player has said it for the last time
local MOST, EACH = 500, 30              -- players, and characters of each one
local LINE = 190                        -- bytes of names in one line
local AGAIN = 120                       -- seconds until the same is said again
local ENOUGH = 3                        -- when that many others have told it, you don't have to
local TERMS = 2                         -- the terms say that others see your characters since this version of them

local saidAt = -AGAIN
local toldAt, pending = {}, {}          -- name -> { teller -> when }, and the names that an answer is due for

-- player -> { at, list = { [other character] = { first, tellers } } }. first: heard from the player himself
local function All()
  return TP.realm.kin
end

local function Size(list)
  local count = 0

  for _ in pairs(list) do
    count = count + 1
  end

  return count
end

local function IsMine(name)
  return TP.realm.people[name] ~= nil
end

-- does this character say that the other one is theirs?
local function Says(name, other)
  if IsMine(name) then
    return IsMine(other)
  end

  local one = All()[name] and All()[name].list[other]

  return one and (one.first or one.tellers and Size(one.tellers) >= 2) and true or false
end

-- The other characters of a player: name -> true when both have said it, false when only this one has.
function TP.Kin(name)
  local kin = {}

  if IsMine(name) then
    for other in pairs(TP.realm.people) do
      kin[other] = other ~= name or nil
    end

    return kin
  end

  for other in pairs(All()[name] and All()[name].list or {}) do
    if Says(name, other) then
      kin[other] = Says(other, name)
    end
  end

  return kin
end

-- one name for all characters of a player, as far as that's sure
function TP.Account(name)
  local first = name

  for other, sure in pairs(TP.Kin(name)) do
    first = sure and other < first and other or first
  end

  return first
end

local function Keep(name, other, teller)
  if name == other or #name > 40 or #other > 40 then
    return
  end

  local all = All()

  if not all[name] then
    local oldest

    for known, one in pairs(all) do
      oldest = (not oldest or one.at < all[oldest].at) and known or oldest
    end

    if oldest and Size(all) >= MOST then
      all[oldest] = nil
    end

    all[name] = { at = time(), list = {} }
  end

  local of = all[name]
  local one = of.list[other]

  if not one and Size(of.list) >= EACH then
    return
  end

  one = one or {}
  of.list[other], of.at = one, time()

  if not teller then
    one.first, one.tellers = true, nil
  elseif not one.first then
    one.tellers = one.tellers or {}

    if Size(one.tellers) < 5 then
      one.tellers[teller] = true
    end
  end

  TP.Changed()
end

-- as many names as fit into a line
local function Names(list)
  local names, long = {}, 0

  table.sort(list)

  for _, name in ipairs(list) do
    if long + #name < LINE then
      names[#names + 1] = name
      long = long + #name + 1
    end
  end

  return Channel.Sober(table.concat(names, ","))
end

-- Somebody wants to know something about a player. If that's you, you say which characters are yours. About others you tell what you've heard from
-- them.
function TP.KinAsked(name)
  if name == TP.name then
    if TP.opt.terms >= TERMS and GetTime() - saidAt >= AGAIN then
      saidAt = GetTime()
      Channel.Say(function()
        local list = {}

        for other, one in pairs(TP.realm.people) do
          list[#list + 1] = other ~= TP.name and time() - (one.seen or time()) < OLD and other or nil
        end

        return #list > 0 and format("mine;%s;?", Names(list)) or nil
      end)
    end

    return
  end

  local known = false

  for _, one in pairs(All()[name] and All()[name].list or {}) do
    known = known or one.first
  end

  if not known or pending[name] then
    return
  end

  pending[name] = true
  TP.After(5 + 12 * random(), function()
    local told, list = 0, {}

    pending[name] = nil

    for _, at in pairs(toldAt[name] or {}) do
      told = told + (GetTime() - at < AGAIN and 1 or 0)
    end

    for other, one in pairs(All()[name] and All()[name].list or {}) do
      list[#list + 1] = one.first and other or nil
    end

    if told < ENOUGH and #list > 0 then
      Channel.Say(format("theirs;%s;%s;?", Channel.Sober(name), Names(list)))
    end
  end)
end

-- somebody who trades has agreed that others see it
function TP.KinAgreed()
  TP.opt.terms = TERMS
end

Channel.On("mine", function(rest, sender)
  local count = 0

  for other in gmatch(match(Channel.Unsober(rest), "^([^;=]+);%?") or "", "[^,]+") do
    count = count + 1

    if count <= EACH then
      Keep(sender, other)
    end
  end
end)

Channel.On("theirs", function(rest, sender)
  local name, list = match(Channel.Unsober(rest), "^([^;,=]+);([^;=]+);%?")
  local count = 0

  -- about himself nobody is a witness, and nobody else knows your characters better than you
  if not name or name == sender or IsMine(name) then
    return
  end

  toldAt[name] = toldAt[name] or {}
  toldAt[name][sender] = GetTime()

  for other in gmatch(list, "[^,]+") do
    count = count + 1

    if count <= EACH and other ~= sender then
      Keep(name, other, sender)
    end
  end
end)

TP.OnStart(function()
  for name, of in pairs(All()) do
    if type(name) ~= "string" or type(of) ~= "table" or type(of.list) ~= "table" or type(of.at) ~= "number" or time() - of.at > OLD then
      All()[name] = nil
    else
      for other, one in pairs(of.list) do
        if type(other) ~= "string" or type(one) ~= "table" then
          of.list[other] = nil
        end
      end
    end
  end
end)
