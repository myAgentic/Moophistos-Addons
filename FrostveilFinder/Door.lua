-- What other addons can ask Frostveil Finder for: how far the account is, what's near, and where to go next. This window can also take the place of
-- theirs, with a way back.

local _, FF = ...

local format = string.format

local door = { version = FF.VERSION }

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

-- the list with the walkthroughs
function door.Walkthrough()
  if Ready() then
    FF.Walkthrough()
  end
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

-- "next to Mike Miller, 9 yd above you"
local function Note(spot, x, y, z)
  local beside, you = FF.Beside(spot), x and FF.FromYou(spot, x, y, z)

  return (beside or you) and (beside or "") .. (beside and you and ", " or "") .. (you or "") or nil
end

local function About(spot, x, y, z)
  return { careful = FF.Careful(spot), spot = spot, name = spot.name or FF.NAMES[spot.kind], kind = spot.kind, map = spot.m, x = spot.x, y = spot.y, zone = spot.zone and spot.zone[2], where = FF.Where(spot), note = not spot.name and
    Note(spot, x, y, z) or nil, sure = not spot.name and FF.Sure(spot) and spot.source ~= "likely", likely = spot.source == "likely", yards = x and FF.Yards(spot, x, y) or nil }
end

-- the nearest ones that you haven't opened: at most so many, on this continent
function door.Near(count)
  local list = {}

  if not Ready() then
    return list
  end

  local x, y, z, m = FF.Here()

  for index, entry in ipairs(x and FF.List(m, x, y) or {}) do
    if index > count then
      break
    end

    list[index] = About(entry.spot, x, y, z)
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
    FF.led = true
    FF.ShowArrow(true)
  elseif not on and FF.led then
    FF.led = nil
    FF.ShowArrow(FF.db.arrow)
  end

  return true
end

-- where to go next, or nil when nothing is left on this continent
function door.Target()
  local spot = Ready() and FF.led and FF.target

  if spot then
    local x, y, z = FF.Here()

    return About(spot, x, y, z)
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

-- takes the last report back
function door.Undo()
  if Ready() then
    FF.Unmark()
  end
end

-- the two kinds that aren't sure: "possible" = found by one player so far, "likely" = predicted
function door.Shows(kind)
  return Ready() and FF.db[kind] and true or false
end

function door.SetShows(kind, on)
  if Ready() and kind == "possible" then
    FF.SetPossible(on and true or false)
  elseif Ready() and kind == "likely" then
    FF.SetLikely(on and true or false)
  end
end

function door.Over()
  return Ready() and FF.Over() or false
end

_G.FrostveilFinder = door
