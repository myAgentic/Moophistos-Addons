-- What other addons can ask Frostveil Finder for: how far the account is, what's near, and where to go next. This window can also take the place of
-- theirs, with a way back.

local _, FF = ...

local format = string.format

local door = { version = FF.VERSION }
local before                            -- was the arrow on before somebody else took over?

local function Ready()
  return FF.db ~= nil and FF.PanelFrame() ~= nil
end

-- shows the window: page is "gifts", "mine", "event" or "groups". x, y: where its middle should be, in the units of the screen
function door.Open(page, x, y)
  if Ready() then
    FF.OpenPage(page or "gifts", x, y)
  end
end

function door.Close()
  if Ready() then
    FF.PanelFrame():Hide()
  end
end

function door.Shown()
  return Ready() and FF.PanelFrame():IsShown() and true or false
end

-- one: { name, picture, open = function(x, y) that shows the other window in the same place }
function door.Host(one)
  if type(one) == "table" and type(one.name) == "string" and type(one.open) == "function" then
    FF.SetHost(one)
  end
end

-- how far your account is: Gifts opened, how many there are, the same for Presents, and your characters { name, class, g, p }
function door.Progress()
  if not Ready() then
    return nil
  end

  local opened, all = FF.Progress()

  return opened.g, all.g, opened.p, all.p, (FF.People())
end

local function About(spot, x, y)
  return { spot = spot, name = spot.name or FF.NAMES[spot.kind], kind = spot.kind, map = spot.m, x = spot.x, y = spot.y, zone = spot.zone and spot.zone[2], where = FF.Where(spot), note = not spot.name and FF.Beside(spot) or
    nil, sure = not spot.name and FF.Sure(spot) and spot.source ~= "likely", likely = spot.source == "likely", yards = x and FF.Yards(spot, x, y) or nil }
end

-- the nearest ones that you haven't opened: at most so many, on this continent
function door.Near(count)
  local list = {}

  if not Ready() then
    return list
  end

  local x, y, _, m = FF.Here()

  for index, entry in ipairs(x and FF.List(m, x, y) or {}) do
    if index > count then
      break
    end

    list[index] = About(entry.spot, x, y)
    list[index].count = entry.count
  end

  return list
end

-- on: this addon looks for the next one all the time, as if its arrow was on, but somebody else shows the way, so the arrow itself stays away
function door.Lead(on)
  if not Ready() then
    return false
  end

  if on and not FF.led then
    before = FF.db.arrow
    FF.led = true
    FF.ShowArrow(true)
  elseif not on and FF.led then
    FF.led = nil
    FF.ShowArrow(before)
  end

  return true
end

-- where to go next, or nil when nothing is left on this continent
function door.Target()
  local spot = Ready() and FF.led and FF.target

  if spot then
    local x, y = FF.Here()

    return About(spot, x, y)
  end
end

function door.Choose(spot)
  return Ready() and FF.Choose(spot, true) or false
end

function door.Skip()
  if Ready() then
    FF.Skip()
  end
end

-- "nothing is here": the same as /fv bad
function door.Report()
  if Ready() then
    FF.FlagHere()
  end
end

_G.FrostveilFinder = door
