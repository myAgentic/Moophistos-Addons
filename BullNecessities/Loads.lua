-- Ebonhold's loadouts. Each of them is a set of Echoes of its own, with its own kept places, rerolls and choices that are still open. You play one of them and can
-- switch to another one at any level. Wishlists are only lists: Ebonhold's own window marks what's on the one that's picked, and nothing else happens with them.
-- The server answers one request after the other, so there's never more than one on its way.

local _, BN = ...

local Echoes = BN.Echoes
local format, gsub, strtrim, sub = string.format, string.gsub, strtrim, string.sub
local max = math.max

local AGAIN = 1.5                       -- seconds until the list is asked for once more after a change
local NAME = 24                         -- letters of a name

local Loads = {}

BN.Loads = Loads

local function Service()
  local service = BN.Part("PerkService")

  return type(service) == "table" and type(service.GetServerBuildSlots) == "function" and service or nil
end

function Loads.Ask()
  local service = Service()

  if service then
    BN.Call(service.RequestServerBuildSlots)
  end
end

-- after a click that changes something on the server
local function Look()
  BN.After(AGAIN, Loads.Ask)
  BN.After(AGAIN + 1.5, BN.Changed)
  BN.Changed()
end

-- The Echoes that you have right now. That's newer than what the server has said about the loadout that you play.
local function Now()
  local list = {}

  for _, one in pairs((Echoes.Mine())) do
    for id, stacks in pairs(one.ids) do
      list[#list + 1] = { spellId = id, quality = Echoes.Quality(id), stacks = stacks, locked = one.kept ~= nil and one.kept[id] ~= nil }
    end
  end

  table.sort(list, function(a, b)
    if a.quality ~= b.quality then
      return a.quality > b.quality
    end

    return a.spellId < b.spellId
  end)

  return list
end

-- What there is, or nil as long as the server hasn't said it: { list = { one, ... }, wishes = { one, ... }, active = its slot, light = the wishlist that's picked, open = how many
-- loadouts one can use, most = how many there can be }. one: { slot, name, active, echoes = { { spellId, quality, stacks, locked, avoid }, ... }, count = stacks, kept,
-- draws = choices that wait there, left, all = of the souvenirs, cost = in gold when it's still shut }
function Loads.State()
  local service = Service()
  local slots = service and BN.Call(service.GetServerBuildSlots)

  if type(slots) ~= "table" or BN.Call(service.AreServerBuildSlotsEnabled) == false then
    return nil
  end

  local state = { list = {}, wishes = {}, active = BN.Call(service.GetServerActiveSlot) or 1, light = BN.Call(service.GetServerActiveDesign) or 0,
    most = BN.Call(service.GetServerMaxSlots) or 1, open = BN.Call(service.GetServerUnlockedSlots) or 1 }

  local function Add(list, slot, one, now)
    local new = { slot = slot, name = one and one.name ~= "" and one.name or BN.Speak("Loadout %d", slot), echoes = now or one and one.echoes or {}, count = 0, kept = 0,
      draws = one and one.missing or 0, left = one and one.memoryRemaining or 0, all = one and one.memoryTotal or 0, from = one }

    for _, echo in ipairs(new.echoes) do
      new.count = new.count + (echo.avoid and 0 or echo.stacks or 1)
      new.kept = new.kept + (echo.locked and 1 or 0)
    end

    list[#list + 1] = new

    return new
  end

  for slot = 1, state.open do
    Add(state.list, slot, slots[slot], slot == state.active and Now() or nil).active = slot == state.active
  end

  -- the next one that can be opened
  if state.open < state.most then
    Add(state.list, state.open + 1).cost = tonumber((BN.Call(service.GetServerSlotCostGold, state.open + 1))) or 0
  end

  for slot, one in pairs(slots) do
    if slot > state.most then
      local wish = Add(state.wishes, slot, one)

      wish.wish, wish.active = true, slot == state.light
    end
  end

  table.sort(state.wishes, function(a, b) return a.slot < b.slot end)

  return state
end

-- why a switch doesn't go right now, or nil
function Loads.No()
  if not Service() then
    return "Ebonhold's Echoes aren't there yet."
  elseif UnitIsDeadOrGhost("player") then
    return "Not while you are dead."
  elseif UnitAffectingCombat("player") then
    return "Not during a fight."
  elseif GetUnitSpeed("player") > 0 then
    return "Stand still for a moment."
  elseif UnitCastingInfo("player") or UnitChannelInfo("player") then
    return "Not while you're casting."
  elseif Echoes.Choice() then
    return "Choose the Echo that's waiting first."
  end
end

local function Run(what, ...)
  local service = Service()
  local ok = service and type(service[what]) == "function" and BN.Call(service[what], ...)

  if ok then
    Look()
  else
    BN.Say("The server is still busy with the last one. Try again in a moment.")
  end

  return ok and true or false
end

function Loads.Switch(slot)
  local why = Loads.No()

  if why then
    BN.Say(why)
    return false
  end

  return Run("ActivateServerBuildSlot", slot)
end

-- a wishlist that Ebonhold's own window marks from now on, or 0 for none
function Loads.Light(slot)
  return Run("ActivateServerBuildSlot", slot)
end

function Loads.Rename(slot, name)
  -- these signs stand between the parts of what the server says
  name = sub(strtrim((gsub(gsub(name or "", "[|;,%c]", " "), "%s+", " "))), 1, NAME)

  return name ~= "" and Run("RenameServerBuildSlot", slot, name) or false
end

-- opens the next loadout, for gold and for all of your characters
function Loads.Unlock(cost)
  if GetMoney() < cost * 10000 then
    BN.Say(format("You need %s gold for it, and you have %s with you.", BN.Number(cost), BN.Number(math.floor(GetMoney() / 10000))))
    return false
  end

  return Run("UnlockServerBuildSlot")
end

function Loads.Drop(slot)
  return Run("DeleteServerBuildSlot", slot)
end

-- A build of ours as a wishlist of Ebonhold's. Every quality has a number of its own there, so all that are good enough go on it.
function Loads.Save(build)
  local list = {}

  local function Add(group, least, stacks, avoid)
    local echo = Echoes.Echo(group, build.class)

    for quality, id in pairs(echo and echo.ids or {}) do
      if quality >= least then
        list[#list + 1] = { spellId = id, stacks = max(1, stacks), avoid = avoid }
      end
    end
  end

  for _, wish in ipairs(build.echoes) do
    Add(wish.g, wish.q or 0, Echoes.Asked(wish, build.class))
  end

  for _, group in ipairs(build.never or {}) do
    Add(group, 0, 1, true)
  end

  table.sort(list, function(a, b) return a.spellId < b.spellId end)

  if not list[1] then
    BN.Say("This build has no Echoes yet.")
    return false
  end

  return Run("UploadServerBuildSlot", 0, sub(gsub(build.name or "Build", "[|;,%c]", " "), 1, NAME), list)
end
