-- The dungeons of the last hour. At level 80 Ebonhold lets an account into ten dungeons an hour, for all characters together, and the server says when each of those ten places is free again. Until it has said
-- so this goes by what it has seen itself. The timer on the screen, the Cowsino and Moovelong all ask here.

local _, BN = ...

local max = math.max
local match = string.match

local TOP, MOST, LONG = 80, 10, 3600

local Hour = { TOP = TOP, MOST = MOST, LONG = LONG }

BN.Hour = Hour

-- What it has seen itself: { at, name, who, left }, the oldest first. Only the last hour.
function Hour.Runs()
  local list = BN.Under(BN.db, "runs")

  for index = #list, 1, -1 do
    if time() - (list[index].at or 0) > LONG then
      table.remove(list, index)
    end
  end

  return list
end

-- How many there were in the last hour, and in how many seconds the next one is free, or nil when there's one now
function Hour.Now()
  local count, wait = BN.DungeonHour()

  if count then
    return count, wait
  end

  local list = Hour.Runs()

  return #list, #list >= MOST and max(1, LONG - (time() - list[#list - MOST + 1].at)) or nil
end

-- How it stands: how many you've done, how many there are, and the seconds until the next one, nil when it's free. nil below level 80.
function Hour.Clock()
  if UnitLevel("player") < TOP then
    return nil
  end

  local count, wait = Hour.Now()

  return count, select(3, BN.DungeonHour()) or MOST, wait
end

-- The places that are taken: { name, left = seconds until it's free again }, the next one first
function Hour.Places()
  local list = BN.DungeonPlaces()

  if not list then
    list = {}

    for index, one in ipairs(Hour.Runs()) do
      list[index] = { name = one.name, left = max(1, LONG - (time() - one.at)) }
    end
  end

  return list
end

-- Back to the dungeons: Moovelong goes on by itself, everybody else gets the game's own finder
function Hour.Go()
  BN.ClosePage("casino")

  if not BN.Level.On() and _G.ToggleLFDParentFrame and not (_G.LFDParentFrame and _G.LFDParentFrame:IsShown()) then
    _G.ToggleLFDParentFrame()
  end
end

local function Entered()
  local here = BN.InDungeon()

  if not here or UnitLevel("player") < TOP then
    return
  end

  local list = Hour.Runs()
  local last = list[#list]

  -- back into the same one after a death or a trip to town
  if last and last.name == here.name and not last.left then
    return
  end

  list[#list + 1] = { at = time(), name = here.name, who = BN.name }
  BN.Changed()
end

BN.On("PLAYER_ENTERING_WORLD", function()
  BN.After(2.5, Entered)
  BN.After(5, function()
    if UnitLevel("player") >= TOP then
      BN.AskDungeonHour()
    end
  end)
end)

-- An Elixir of Renewal has been drunk: a raid gives loot again, and players say that the dungeons of this hour are free again as well. The server's own list knows it best, so that one is asked for. As long as it hasn't said
-- anything at all, what has been seen here counts as gone.
BN.Hear("1245", function(text)
  if not match(text, "^OK|") then
    return
  end

  if not BN.DungeonHour() then
    BN.db.runs = {}
  end

  for _, wait in ipairs({ 1, 4 }) do
    BN.After(wait, BN.AskDungeonHour)
  end

  BN.Changed()
end)

-- "Alt: instance reset" in the chat means that the next visit is a new one
BN.On("CHAT_MSG_SYSTEM", function(text)
  local pattern = INSTANCE_RESET_SUCCESS and BN.Pattern(INSTANCE_RESET_SUCCESS)
  local list = pattern and text and match(text, pattern) and Hour.Runs()

  if list and list[#list] then
    list[#list].left = true
    BN.Changed()
  end
end)
