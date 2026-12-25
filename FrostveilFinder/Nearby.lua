-- Who stands next to a Gift, and how high it lies. Gifts lie within a few yards of an NPC who never moves, so a name helps
-- more than coordinates do, above all in a house with several floors, in a cave or on a tower.

local _, FF = ...

local abs, floor, sqrt = math.abs, math.floor, math.sqrt
local format, gmatch, gsub, upper = string.format, string.gmatch, string.gsub, string.upper

local CELL, LOWEST = 256, 400           -- how Npcs.lua is packed
local REACH, BESIDE = 40, 10            -- yards: the farthest NPC worth naming, and who counts as next to it
local LEVEL = 5                         -- yards up or down that are another floor
local AROUND = 25                       -- yards within which somebody on another floor is worth a word
local CROWD = 8                         -- yards that one of many with the same name has to be closer to be named instead
local HERE = 150                        -- yards from which it matters whether you have to go up or down

-- calls found(name, yards, z, alone) for everybody around; alone: nobody else has that name
local function Each(m, x, y, yards, found)
  local cells = FF.NPCS[m]

  if not cells then
    return
  end

  for cx = floor((x - yards) / CELL), floor((x + yards) / CELL) do
    for cy = floor((y - yards) / CELL), floor((y + yards) / CELL) do
      for place, name in gmatch(cells[cx * 1000 + cy] or "", "(......)([^\n]+)\n") do
        local first = FF.Number(place, 1, 2)
        local dx = cx * CELL + floor(first / 2) / 8 - x
        local dy = cy * CELL + FF.Number(place, 3, 2) / 8 - y
        local away = sqrt(dx * dx + dy * dy)

        if away <= yards then
          found(name, away, FF.Number(place, 5, 2) - LOWEST, first % 2 == 1)
        end
      end
    end
  end
end

-- the NPC to look for: { name, yards, z }, or nil. Presents lie under the trees, nobody needs help with those.
function FF.Nearby(spot)
  if spot.name then
    return spot.near  -- the merchant or a boss, see Event.lua
  elseif spot.kind ~= "g" or spot.source == "seen" then
    return nil
  end

  if spot.near == nil then
    local best

    Each(spot.m, spot.x, spot.y, REACH, function(name, yards, z, alone)
      local rank = yards + (alone and 0 or CROWD) + (spot.z and abs(spot.z - z) >= LEVEL and REACH or 0)

      if not best or rank < best.rank then
        best = { name = name, yards = yards, z = z, rank = rank }
      end
    end)

    spot.near = best or false
  end

  return spot.near or nil
end

-- Not every player's game tells the height, so not every find has one. Then it's that of the NPC next to it.
function FF.HeightOf(spot)
  local near = not spot.z and not spot.name and FF.Nearby(spot)

  return spot.z or near and near.yards <= BESIDE and near.z or nil
end

-- "next to Kadrak"
function FF.Beside(spot)
  local near = not spot.name and FF.Nearby(spot)

  return near and (near.yards <= BESIDE and "next to " .. near.name or format("%d yd from %s", near.yards + 0.5, near.name))
end

-- "7 yd above Innkeeper Farley", when there is another floor
local function Floor(spot)
  local z = FF.HeightOf(spot)
  local closest, text = AROUND

  if z and spot.kind == "g" then
    Each(spot.m, spot.x, spot.y, AROUND, function(name, yards, his)
      if abs(z - his) >= LEVEL and yards < closest then
        closest, text = yards, format("%d yd %s %s", abs(z - his) + 0.5, z > his and "above" or "below", name)
      end
    end)
  end

  return text
end

-- "7 yd above you", once you are close
function FF.FromYou(spot, x, y, z)
  local height = z and FF.Yards(spot, x, y) < HERE and FF.HeightOf(spot)

  if height and abs(height - z) >= LEVEL then
    return format("%d yd %s you", abs(height - z) + 0.5, height > z and "above" or "below")
  end

  return nil
end

function FF.TipNearby(tooltip, spot)
  local beside, other = FF.Beside(spot), Floor(spot)
  local x, y, z, m = FF.Here()
  local you = m == spot.m and FF.FromYou(spot, x, y, z)
  local text = (beside or "") .. (beside and other and ", " or "") .. (other or "")

  if text ~= "" then
    tooltip:AddLine(gsub(text, "^%l", upper) .. ".", 1, 0.82, 0.45, 1)
  end

  if you then
    tooltip:AddLine(gsub(you, "^%l", upper) .. ".", 1, 0.82, 0.45)
  end
end
