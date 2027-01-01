-- Places as links in the chat. "[Map: Westfall 41.7, 78.5]" is only words for the game, so it can be said in every chat, and everybody can read it. Whoever has this addon sees a link instead, and a click lets
-- Moophisto point the way there. A right-click on the line that you're writing in Moo Chat has where you are and where he points right now (Moophisto's wish, January 1, 2027).
--
-- The zone always has its English name, whatever language somebody plays in. What others have written counts only when there's such a zone and the two numbers are on its map, and it leads nobody anywhere before a click.

local _, BN = ...

local find, format, gsub, match = string.find, string.format, string.gsub, string.match

local COLOR = "|cff8fe08f"
local PATTERN = "%[Map: ([^%[%]|#]+)%]"
local REACH = 15                        -- yards: the numbers have one digit behind the point, and in the biggest zones that's ten yards

local Coords = {}

BN.Coords = Coords

-- the words for the chat, or nil when the spot is on none of the maps
function Coords.Text(spot)
  local zone = spot and spot.map and spot.x and spot.y and (spot.zone or BN.ZoneAt(spot.map, spot.x, spot.y))

  if not zone then
    return nil
  end

  local text = format("%s %.1f, %.1f", zone.name, BN.Percent(zone, spot.x, spot.y))

  return Coords.Read(text) and "[Map: " .. text .. "]" or nil
end

-- "Westfall 41.7, 78.5" -> the spot, or nil when it isn't one
function Coords.Read(words)
  local name, px, py = match(words or "", "^%s*(%a[%a' ]*) (%d%d?%d?%.?%d?%d?), ?(%d%d?%d?%.?%d?%d?)%s*$")
  local zone = name and BN.ZoneNamed(name)

  px, py = tonumber(px), tonumber(py)

  if not zone or not px or not py or px > 100 or py > 100 then
    return nil
  end

  local x, y = BN.World(zone, px, py)

  return { map = zone.map, x = x, y = y, zone = zone, reach = REACH }
end

-- where you are, or nil and why not
function Coords.Mine()
  local x, y, _, map = BN.Here()
  local text = x and Coords.Text({ map = map, x = x, y = y })

  if text then
    return text
  end

  return nil, IsInInstance() and "There are no coordinates in a dungeon." or "I don't know where you are right now. Is the world map open? Close it and try again."
end

-- where he points right now, or nil
function Coords.Led()
  return Coords.Text(BN.Target())
end

-- The lines of the menu for the two of them, with the place itself in the words
function Coords.Menu()
  local mine, led = Coords.Mine(), Coords.Led()
  local list = { { "here", mine and BN.Speak("Where I am: %s", match(mine, "^%[Map: (.*)%]$")) or "Where I am",
    "Your zone and your coordinates. Whoever has this addon clicks on them, and Moophisto points the way. All others can read them." } }

  if led then
    list[2] = { "led", BN.Speak("Where Moophisto points: %s", match(led, "^%[Map: (.*)%]$")), "The place that he leads you to right now." }
  end

  return list
end

-- a click on one of these lines. Says whether it was one.
function Coords.Put(what)
  if what ~= "here" and what ~= "led" then
    return false
  end

  local text, why

  if what == "here" then
    text, why = Coords.Mine()
  else
    text, why = Coords.Led(), "He isn't pointing anywhere any more."
  end

  if text then
    BN.Links.Put(text)
  else
    BN.Say(why)
  end

  return true
end

-- In the chat

function Coords.Has(text)
  return type(text) == "string" and find(text, "[Map: ", 1, true) ~= nil
end

-- who: whoever has said it. A link becomes words first, like in LinkTo.lua.
function Coords.Dress(text, who)
  return (gsub(Coords.Plain(text), PATTERN, function(words)
    return Coords.Read(words) and format("%s|Hbnmap:%s:%s|h[Map: %s]|h|r", COLOR, who or "", gsub(words, " ", "_"), words) or nil
  end))
end

function Coords.Plain(text)
  if type(text) == "string" and find(text, "|Hbnmap:", 1, true) then
    text = gsub(text, "|c%x%x%x%x%x%x%x%x|Hbnmap:[^|]*|h(%[.-%])|h|r", "%1")
    text = gsub(text, "|Hbnmap:[^|]*|h(%[.-%])|h", "%1")
  end

  return text
end

-- rest: what's behind "bnmap:" in the link. There are no spaces in there.
local function Parts(rest)
  local who, words = match(rest or "", "^([^:]*):(.+)$")

  return Coords.Read(words and gsub(words, "_", " ")), who ~= "" and who ~= BN.name and who or nil
end

function Coords.Tip(tooltip, rest)
  local spot, who = Parts(rest)

  if not spot then
    return
  end

  local far = BN.Far(spot)

  tooltip:AddLine(BN.Where(spot), 1, 0.83, 0.45)

  if who then
    tooltip:AddLine(BN.Speak("Shared by %s", who), 0.72, 0.66, 0.74)
  end

  if far then
    tooltip:AddLine(BN.Speak("%s yards from you", BN.Number(BN.Round(far))), 0.72, 0.66, 0.74)
  end

  tooltip:AddLine(BN.Tongue(BN.Mode() and "Click: Moophisto leaves what he's doing and points the way there.\nShift-click: into the line that you're writing."
    or "Click: Moophisto points the way there.\nShift-click: into the line that you're writing."), 0.85, 0.8, 0.86, true)
end

-- a click on a link
function Coords.Open(rest)
  local spot, who = Parts(rest)

  if spot then
    BN.Lead.Begin(spot, who and BN.Speak("Shared by %s", who) or "A shared place")
  end
end
