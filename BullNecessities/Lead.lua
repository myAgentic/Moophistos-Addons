-- The hand to one single place, without a route around it: a Torment Master in Dalaran, a waystone. Other addons can ask for it, too.

local _, BN = ...

local format = string.format

local THERE = 6                         -- yards

local Lead = {}

BN.Lead = Lead

local place                             -- { spot, title }

function Lead.On()
  return place ~= nil
end

-- spot: { map, x, y, beside = who stands there, on = what leads on to the next one of several, reach = so close is there, in yards, around = what one looks for is all around it, how = "crowd" with who or kind = and he leads on from one group of them to the next, see Rounds.lua }
function Lead.Begin(spot, title)
  place = { spot = spot, title = title }
  BN.SetMode("lead")
end

function Lead.Spot()
  return place and place.spot
end

function Lead.End()
  place = nil
end

function Lead.Show()
  if not place then
    return nil
  end

  local far = BN.Far(place.spot)
  local stone = BN.Trip(place.spot)
  local there = far and far <= (place.spot.reach or THERE)

  return { title = place.title, line = BN.Where(place.spot), target = BN.Rounds.Stop(place.spot), note = there and (place.spot.around and "They're all around you" or place.spot.beside or "You're there") or place.spot.beside,
    button = there and place.spot.on and { "Next one", place.spot.on, "On to the next one. It also goes on by itself as soon as the game counts this one." } or there and { "Done", function() BN.SetMode(nil) end, "Moophisto is free again." } or stone and { "Teleport", function() BN.Go(stone) end, format("To %s, it's close to it.", stone.name) } or nil,
    other = (not there or place.spot.on) and { "Stop", function() BN.SetMode(nil) end, "Moophisto is free again." } or nil }
end

-- among many of them it looks twice a second whether he leads to the next group by now
local shown

BN.Start(function()
  BN.Every(0.5, function()
    local target = place and place.spot.how == "crowd" and BN.Rounds.Stop(place.spot) or nil

    if target ~= shown then
      shown = target
      BN.Changed()
    end
  end)
end)
