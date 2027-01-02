-- "What do you want to do?" (Moophisto's order, January 1, 2027): one click wakes the modules for that, and the others rest until you need them. Moo Chat, your builds, loot, vendoring, rerolls and Moo's Meter
-- are always there. A module that rests isn't switched off: whatever leads to it brings it back at once, without a question, until the next choice. What somebody has chosen himself stronger than any of this:
-- a module that's switched off in the settings stays off (Switch.lua), and one that's always on never rests.
-- What you want to do is kept for each character, because a banker and a raider don't do the same.

local _, BN = ...

local Activity = {}

BN.Activity = Activity

-- { key, name, tip, his picture, the modules for it, the page that it begins on, other words for /bull do }
local LIST = {
  { key = "level", name = "Level up", tip = "From 1 to 80, step by step, with the contracts of your zone.", moo = 2, modules = { "level", "routes" }, page = "level", words = { "leveling", "levelling", "moovelong" } },
  { key = "dungeon", name = "Dungeons and raids", tip = "Timers for bosses, and who has looted what this week.", moo = 15, modules = { "bossmods", "raids" }, page = "raids", words = { "dungeons", "raid", "raids" } },
  { key = "board", name = "Call board routes", tip = "All contracts of a zone, one after the other.", moo = 1, modules = { "routes" }, page = "routes", words = { "route", "routes", "contract", "contracts" } },
  { key = "portal", name = "Portals", tip = "From one Demonic Portal to the next, with the timers for them.", moo = 13, modules = { "portal" }, page = "portal", words = { "portals" } },
  { key = "farm", name = "Farm and gather", tip = "Materials, herbs, ore, chests, and one key for fishing.", moo = 10, modules = { "farm", "fishing", "money" }, page = "farm", words = { "gather", "gathering", "farming", "fishing" } },
  { key = "craft", name = "Professions and gold", tip = "Learn them from 1 to 450, craft in a queue, buy and sell.", moo = 5, modules = { "path", "crafts", "panel", "farm", "money" }, page = "crafts",
    words = { "professions", "profession", "craft", "crafting", "gold", "trade", "auction" } },
  { key = "collect", name = "Collect", tip = "Mounts, companions, looks and achievements.", moo = 22, modules = { "stable", "moodex", "medals", "zoo" }, page = "stable", words = { "collecting", "mounts", "pets" } },
  { key = "play", name = "Just play", tip = "Only the basics. Everything else is paused.", moo = 12, modules = {}, words = { "nothing", "calm", "lite" } },
  { key = "everything", name = "Everything", tip = "All modules are active.", moo = 27, words = { "all", "full" } },
}

-- Those that rest when they aren't needed. All others are always there, or a matter of taste like MooUI, or addons of their own like MooRanks.
local RESTS = { level = true, routes = true, bossmods = true, raids = true, portal = true, farm = true, fishing = true, path = true, crafts = true, money = true, panel = true, stable = true, moodex = true, medals = true,
  zoo = true, herdbook = true, maker = true, web = true, casino = true }

-- what leads you, and the module that it belongs to, when they don't have the same name
local WHOSE = { nodes = "farm" }

-- These have something going on that has to end well, like your cards at the poker table. So they wait for that.
local ENDS = { "casino", "bossmods" }

local by, wants = {}, {}
local waits                             -- the one that waits for the end of a fight
local still = {}                        -- modules that are about to rest, as soon as they're done

for _, one in ipairs(LIST) do
  by[one.key], wants[one.key] = one, {}

  for _, name in ipairs(one.modules or {}) do
    wants[one.key][name] = true
  end
end

Activity.LIST = LIST

-- the key of what you want to do, and of the one that waits for the end of the fight, or nil
function Activity.Now()
  local key = BN.me and BN.me.activity

  return by[key] and key or "everything", waits
end

-- has somebody ever chosen one on this character?
function Activity.Chosen()
  return BN.me ~= nil and by[BN.me.activity] ~= nil
end

-- is it anything but all of them?
function Activity.On()
  return Activity.Now() ~= "everything"
end

-- can a module rest at all?
function Activity.Can(name)
  return RESTS[name] or false
end

-- Always there, whatever you do: like the modules that are switched off this counts for the whole account
function Activity.Always(name)
  return BN.Under(BN.opt, "always")[name] and true or false
end

-- does a module rest right now?
function Activity.Rests(name)
  -- one that somebody has switched off himself doesn't rest, it's off
  if not RESTS[name] or not BN.me or not Activity.On() or BN.Switch.Never(name) then
    return false
  end

  return not (wants[Activity.Now()][name] or still[name] or BN.Under(BN.me, "awake")[name] or Activity.Always(name))
end

-- the names of those that do: one that's switched off isn't among them
function Activity.Asleep()
  local list = {}

  for _, page in ipairs(BN.AllPages()) do
    if Activity.Rests(page.name) then
      list[#list + 1] = BN.Switch.Title(page.name)
    end
  end

  return list
end

-- and how many that are
function Activity.Resting()
  return #Activity.Asleep()
end

-- the names of the modules that an activity brings, without those that are switched off or not there
function Activity.Brings(key)
  local list = {}

  for _, name in ipairs(by[key] and by[key].modules or {}) do
    if BN.HasPage(name) and BN.Switch.There(name) and not BN.Switch.Never(name) then
      list[#list + 1] = BN.Switch.Title(name)
    end
  end

  return list
end

-- those that are there although the activity doesn't need them: somebody has opened them since, or wants them always
function Activity.Extra()
  local list = {}

  for _, page in ipairs(Activity.On() and BN.AllPages() or {}) do
    local name = page.name

    if RESTS[name] and not wants[Activity.Now()][name] and BN.Switch.There(name) and BN.Switch.On(name) then
      list[#list + 1] = BN.Switch.Title(name)
    end
  end

  return list
end

-- the page that an activity begins on, or nil
function Activity.Page(key)
  local name = by[key] and by[key].page

  -- without the Tradesman Panel the page with the professions only says where to get it
  if name == "crafts" and not BN.Switch.There("crafts") then
    name = "path"
  end

  return name and BN.HasPage(name) and not BN.Switch.Never(name) and name or nil
end

local function Layout()
  BN.Modules.Fill()
  BN.LayoutDoors()
  BN.Changed()
end

-- somebody needs it: it's there until the next choice
function Activity.Wake(name)
  if Activity.Rests(name) then
    BN.Under(BN.me, "awake")[name] = true
    Layout()
  end
end

local function Busy(name)
  for _, one in ipairs(BN.Halt.List(name)) do
    if one[3] ~= "stays" then
      return true
    end
  end

  return false
end

-- what's open or leads you belongs to a module that rests now
local function Calm(before)
  for name in pairs(before) do
    if Activity.Rests(name) then
      local mode = BN.Mode()

      if mode and (WHOSE[mode] or mode) == name then
        BN.SetMode(nil)
      end

      -- your weapons come back
      if name == "fishing" then
        BN.Call(BN.Fishing.Weapons() and BN.Fishing.Back)
      end

      BN.ClosePage(name)
    end
  end
end

function Activity.SetAlways(name, on)
  if RESTS[name] then
    BN.Under(BN.opt, "always")[name] = on and true or nil

    if not on then
      BN.Under(BN.me, "awake")[name] = nil
      Calm({ [name] = true })
    end

    Layout()
  end
end

local function Turn(key)
  local before = {}

  for name in pairs(RESTS) do
    before[name] = BN.HasPage(name) and BN.Switch.On(name) or nil
  end

  waits = nil
  wipe(still)

  for _, name in ipairs(ENDS) do
    still[name] = before[name] and not wants[key][name] and Busy(name) or nil
  end

  BN.me.activity, BN.me.awake = key, nil
  Calm(before)
  Layout()

  local rest = Activity.Resting()

  if key == "everything" then
    BN.Say("All of your modules are there again.")
  elseif rest == 0 then
    BN.Say("%s.", BN.Tongue(by[key].name))
  else
    BN.Say("%s. %s, and each one is back as soon as you open it.", BN.Tongue(by[key].name), BN.Tongue(BN.Plural(rest, "other module is paused", "other modules are paused")))

    -- once for each account: where the way back is
    if not BN.db.activitytold then
      BN.db.activitytold = true
      BN.Say("Nothing is lost. To change it: Activities in Moo's Goals, or type /bull do.")
    end
  end
end

-- One click, no question. Not in a fight: then it comes after it, and a click on the one that's on takes that back. Returns "now", "later", "stays", or nil for something that nobody knows.
function Activity.Do(key)
  if not by[key] or not BN.me then
    return nil
  elseif waits and waits ~= key and key == Activity.Now() and (UnitAffectingCombat("player") or InCombatLockdown()) then
    waits = nil
    BN.Say("%s stays on.", BN.Tongue(by[key].name))
    BN.Changed()

    return "stays"
  elseif UnitAffectingCombat("player") or InCombatLockdown() then
    waits = key
    BN.Say("%s: right after this fight.", BN.Tongue(by[key].name))
    BN.Changed()

    return "later"
  end

  Turn(key)

  return "now"
end

-- what a word means, in any way that somebody might write it: "portals", "Level up"
function Activity.Find(word)
  word = BN.Plain(word)

  for _, one in ipairs(word ~= "" and LIST or {}) do
    if word == one.key or word == BN.Plain(one.name) or word == BN.Plain(BN.Tongue(one.name)) then
      return one.key
    end

    for _, other in ipairs(one.words) do
      if word == other then
        return one.key
      end
    end
  end
end

-- /bull do, or /bull do portals
function Activity.Command(word)
  local key = Activity.Find(word or "")

  if key then
    Activity.Do(key)
  else
    BN.OpenPage("goals", "do")
  end
end

BN.On("PLAYER_REGEN_ENABLED", function()
  local key = waits

  if key then
    -- the game needs a moment until it lets somebody change things again
    BN.After(0.2, function()
      if waits == key and not UnitAffectingCombat("player") then
        Turn(key)
      end
    end)
  end
end)

BN.Start(function()
  BN.Every(1, function()
    -- it has been knocked over by something else, like a fight that ended without a word from the game
    if waits and not UnitAffectingCombat("player") and not InCombatLockdown() then
      Turn(waits)
    end

    for name in pairs(still) do
      if not Busy(name) then
        still[name] = nil
        Calm({ [name] = true })
        Layout()
      end
    end
  end)
end)

BN.Noted(function()
  local list = {}

  for name in pairs(BN.me and BN.me.awake or {}) do
    list[#list + 1] = name
  end

  table.sort(list)

  return "Does " .. (Activity.Chosen() and Activity.Now() or "everything, never asked") .. (list[1] and ", awake: " .. table.concat(list, " ") or "")
end)
