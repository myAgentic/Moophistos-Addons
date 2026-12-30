-- Finding the world bosses, when they died and when they come back. Nobody has said how long that takes, so the addon works it out:
-- in the zone of a boss it looks for him all the time, on your target and your group's, under the mouse, on name plates, in the
-- combat log and by his name. Whoever meets him alive, with any health, tells everybody with the addon, and so does whoever finds him
-- with none, sees him die, or stands at his place without him. The time between a kill and seeing the boss again is never shorter
-- than he needs to come back, so the shortest one that was seen is the best guess, and it gets better with every kill.
--
-- For every boss there is a list of rounds, the newest last. A round starts with his death. All times are in seconds of this
-- computer's clock, and false when they aren't known:
--   [1] killed   when he died, at the latest
--   [2] back     when somebody saw him alive again for the first time after that
--   [3] gone     when somebody last looked and he was not back yet: his body lay there, or nobody stood at his place
--   [4] seen     when somebody last saw him alive
--   [5] slack    how much earlier he may have died, in seconds: 0 when somebody saw it, more when somebody only found the body
--   [6] health   in percent, when he was last seen
--
-- What goes to the others is how long ago all that was, because no two clocks are the same: 21 characters for a round,
--   his number (1), killed (3), slack (2), back, gone and seen (3 each), health (1), where he stands (5).
-- Times are in steps of 5 seconds, plus 1, and 0 means that it isn't known. In the channel that is "FV1 boss;<round><checksum>".
-- Whoever has just joined gets the last rounds in a whisper, "times;<rounds>". The merchant has a number as well, so that one player
-- who has talked to her is enough to tell everybody where she stands.

local _, FF = ...
local CreateFrame = MooSize.Frame

local abs, floor, max, min, random = math.abs, math.floor, math.max, math.min, math.random
local find, format, lower, sub = string.find, string.format, string.lower, string.sub
local concat, insert, remove, sort = table.concat, table.insert, table.remove, table.sort

local KEPT, SENT = 6, 3                 -- rounds of a boss that are kept, and that a newcomer gets
local STEP = 5                          -- seconds
local SIZE, PER_WHISPER = 21, 11        -- characters of a round, rounds in a whisper
local OLDEST = 11 * 86400               -- seconds; the event is over by then
local SAME = 120                        -- seconds within which two reports mean the same kill, and in which nobody comes back
local BODY = 3600                       -- seconds that a body may have been lying there
local VAGUE = 180                       -- seconds of slack from which a time is only an upper limit
local STALE, OLD = 300, 3600            -- seconds after which a sighting is worth telling again, and says little
local LOOK, REST = 5, 10                -- seconds between two looks at the combat log, and after somebody with his name was close
local START = 60                        -- seconds after login until the others have told what they know
local KNOWN, OFFER = 120, 600           -- seconds after news about him in which nobody has to look, and until you get the button for the
                                        -- same boss again
local STAND, LOOKS = 45, 8              -- yards from his place, and seconds in a row without him, that mean he isn't there
local NEAR = 600                        -- yards from where he is said to be that a report about his place may be off
local LEVEL, TELL_LEVEL = 78, 75        -- whoever is below that isn't the boss, and can't fight one
local SOON = 300                        -- seconds before he is expected that you get a word
local NOTHING = "AAAAA"                 -- no place
local UNITS = { "target", "focus", "targettarget", "pettarget" }

local rounds                            -- by boss
local byName = {}
local checked = {}                      -- by the number the game gives everybody: whether that's the boss, or just has his name
local waiting = {}                      -- by boss: when to tell the others, unless somebody else does first
local shared = {}                       -- by boss: { seen, gone }, what everybody has heard already
local told, offered = {}, {}            -- by boss: the kill you have been told about as "soon back", and when you got the button
local lying = {}                        -- by boss: true from when you saw him dead until his body is gone
local plates, children = {}, 0          -- name plates: { frame, name, level, skull, bar }, and how many frames have been looked at
local nextLog, nextSearch, looks = 0, 0, 0

local function Now()
  return time()
end

local function Last(id)
  local list = rounds[id]

  return list and list[#list]
end

-- a number of seconds for a text, 90 = "2 min"
local function Span(seconds)
  if seconds < 60 then
    return "1 min"
  elseif seconds < 5400 then
    return format("%d min", floor(seconds / 60 + 0.5))
  end

  return format("%d h %d min", floor(seconds / 3600), floor(seconds % 3600 / 60))
end

FF.Span = Span

-- after something new: a round ends when the next one begins, and nobody missed him any more once he was back
local function Settle(list)
  sort(list, function(one, other) return (one[1] or 0) < (other[1] or 0) end)

  for index, round in ipairs(list) do
    local after = list[index + 1]
    local ends = after and after[1]

    -- he was killed, so he had been back
    if ends and round[1] and (not round[2] or round[2] > ends) then
      round[2] = ends
    end

    if ends and round[4] and round[4] > ends then
      round[4] = ends
    end

    if round[2] and round[3] and round[3] >= round[2] then
      round[3] = false
    end
  end

  while #list > KEPT do
    remove(list, 1)
  end
end

local function List(id)
  rounds[id] = rounds[id] or {}

  return rounds[id]
end

-- the round that a moment belongs to
local function RoundAt(id, at)
  local list = List(id)

  for index = #list, 1, -1 do
    if not list[index][1] or list[index][1] <= at then
      return list[index]
    end
  end

  return nil
end

-- Adds a kill: he died at that time, or up to so many seconds earlier. Returns whether it was a new one. Two reports whose times fit
-- together are the same kill, and then it happened in the time that both allow.
local function Killed(id, at, slack)
  local list = List(id)

  for _, round in ipairs(list) do
    if round[1] and at - slack <= round[1] + SAME and round[1] - round[5] <= at + SAME then
      if slack < round[5] then
        local latest, earliest = min(at, round[1]), max(at - slack, round[1] - round[5])

        round[1], round[5] = latest, max(0, latest - earliest)
        Settle(list)
      end

      return false
    end
  end

  insert(list, { at, false, false, false, slack, false })
  Settle(list)

  return true
end

-- adds that somebody saw him alive; returns whether that is the first time in this round
local function Met(id, at, health)
  local round = RoundAt(id, at)

  if not round then
    round = { false, false, false, false, 0, false }
    insert(rounds[id], round)
    Settle(rounds[id])
  elseif round[1] and at - round[1] < SAME then
    return false
  end

  local first = not round[2] or at < round[2]

  round[2] = first and at or round[2]

  if not round[4] or at >= round[4] then
    round[4], round[6] = at, health or false
  end

  if round[3] and round[3] >= round[2] then
    round[3] = false
  end

  return first
end

-- adds that he was not back at that time; returns whether that says anything
local function Missed(id, at)
  local round = Last(id)

  if not round or not round[1] or round[2] or at - round[1] < STALE then
    return false
  end

  round[3] = max(round[3] or 0, at)

  return true
end

-- adds that somebody found his body; returns whether that was a kill nobody knew of
local function Found(id, at)
  local round = Last(id)

  if round and round[1] and not round[2] and at - round[1] < BODY then
    Missed(id, at)
    return false
  end

  -- after he was last seen alive, and not longer ago than a body lies there
  return Killed(id, at, at - max(round and round[4] or 0, round and round[1] or 0, at - BODY))
end

-- How long he takes to come back: seconds, how many kills that is from, and whether those were his own. Or nil.
-- The shortest time that was ever seen counts, unless he was missed twice for longer than that since then. What another boss took is
-- only a guess for him, so there once is enough, and so is it when he is missing right now.
function FF.Respawn(id)
  local spans = {}

  for boss, list in pairs(rounds) do
    for _, round in ipairs(list) do
      if round[1] and round[2] then
        insert(spans, { round[2] - round[1] + round[5], boss == id, round[1] })
      end
    end
  end

  sort(spans, function(one, other) return one[1] < other[1] end)

  for _, span in ipairs(spans) do
    local against = 0

    for index, round in ipairs(rounds[id] or {}) do
      local counts = round[1] and (round[1] > span[3] or not span[2] and not rounds[id][index + 1])

      if counts and round[3] and round[3] - round[1] > span[1] * 1.1 + 60 then
        against = against + 1
      end
    end

    if against < (span[2] and 2 or 1) then
      return span[1], #spans, span[2]
    end
  end

  return nil
end

-- What is known about him right now: a word, the seconds that belong to it, and how many seconds earlier it may be.
--   "there"  seen alive that long ago            "dead"  killed that long ago, and nobody knows for how long
--   "back"   back in about that many seconds     "due"   should have been back that long ago
function FF.BossState(id)
  local round, now = Last(id), Now()

  if not round then
    return nil
  elseif round[4] or not round[1] then
    return "there", now - (round[4] or now), 0
  end

  local span = FF.Respawn(id)

  if not span then
    return "dead", now - round[1], round[5]
  end

  local left = round[1] + span - now

  return left > 0 and "back" or "due", abs(left), round[5]
end

local GREEN, GOLD, WHITE, GREY = "|cff60e070", "|cffffd100", "|cffffffff", "|cff8a8a8a"

-- the same in a few words, for a list
function FF.BossWord(id)
  local state, seconds, slack = FF.BossState(id)

  if state == "there" then
    local health = Last(id)[6]

    if seconds < STALE then
      return GREEN .. (health and health < 100 and seconds < 60 and format("he's there, %d%%", health) or "he's there") .. "|r"
    end

    return (seconds < OLD and GREEN or GREY) .. "seen " .. Span(seconds) .. " ago|r"
  elseif state == "back" then
    return WHITE .. (slack > VAGUE and "back within " or "back in ~") .. Span(seconds) .. "|r"
  elseif state == "due" then
    return GOLD .. "back any time|r"
  elseif state == "dead" then
    return WHITE .. (slack > VAGUE and "found dead" or "dead for " .. Span(seconds)) .. "|r"
  end

  return GREY .. "no news yet|r"
end

-- "Killed 10 min ago", or how it is when somebody only found him
local function Death(round)
  local ago = Now() - round[1]

  return round[5] > VAGUE and format("Found dead %s ago, killed at most %s before that.", Span(ago), Span(round[5]))
    or format("Killed %s ago.", Span(ago))
end

-- and at length, for his tooltip
function FF.TipBoss(tooltip, id)
  local state, seconds, slack = FF.BossState(id)
  local span, count, own = FF.Respawn(id)
  local round = Last(id)

  if state == "there" then
    tooltip:AddLine((seconds < 60 and "Seen alive just now" or format("Seen alive %s ago", Span(seconds)))
      .. (round[6] and format(", with %d%% health.", round[6]) or "."), 0.38, 0.88, 0.44)
  elseif state then
    tooltip:AddLine(Death(round) .. (state == "back"
      and format(" He should be back %s %s.", slack > VAGUE and "within the next" or "in about", Span(seconds)) or state == "due"
      and format(" He was expected %s ago, so he can be back any time.", Span(seconds)) or ""), 1, 1, 1, 1)
  else
    tooltip:AddLine("Nobody with this addon has seen him yet.", 0.7, 0.7, 0.7)
  end

  if state and round[3] and state ~= "there" then
    tooltip:AddLine(format("He was not back yet %s ago.", Span(Now() - round[3])), 0.7, 0.7, 0.7)
  end

  if span then
    tooltip:AddLine(format("A prediction: %s was the shortest time between a kill and seeing %s again, from %d %s so far.", Span(span),
      own and "him" or "another boss", count, count == 1 and "kill" or "kills"), 0.7, 0.7, 0.7, 1)
  else
    tooltip:AddLine("How long he takes to come back isn't known yet. The addon learns it from the kills of all players who have it.",
      0.7, 0.7, 0.7, 1)
  end
end

-- packing

local function PackAge(at, now)
  return FF.Write(at and min(max(floor((now - at) / STEP + 0.5), 0) + 1, 262143) or 0, 3)
end

local function PackPlace(place)
  if place.rough then
    return NOTHING
  end

  return FF.Write(floor(place.px * 100 + 0.5) * 2 ^ 14 + floor(place.py * 100 + 0.5), 5)
end

local function PackRound(place, round, now)
  return FF.Write(place.number, 1) .. PackAge(round[1], now) .. FF.Write(min(floor((round[5] or 0) / STEP + 0.5), 4095), 2)
    .. PackAge(round[2], now) .. PackAge(round[3], now) .. PackAge(round[4], now)
    .. FF.Write(round[6] and floor(round[6] * 0.6) + 1 or 0, 1) .. PackPlace(place)
end

local function UnpackAge(text, at, now)
  local steps = FF.Number(text, at, 3)

  return steps > 0 and now - (steps - 1) * STEP or false
end

-- News, in chat: everybody hears that a boss is up or dead. How to get to him, and that he should be back soon, is for characters who
-- can use it and haven't looted him today.

local function Useful(place)
  return UnitLevel("player") >= TELL_LEVEL and not FF.Looted(place)
end

-- " with 63% health", when he has less than all of it
local function Wounded(round)
  return round[6] and round[6] < 100 and format(" with %d%% health", round[6]) or ""
end

local function TellUp(place)
  local useful = Useful(place)

  if not FF.db.bossnews then
    return
  end

  FF.Say("%s is up%s: %s.%s", place.name, Wounded(Last(place.id)), FF.Where(place), useful
    and format(" |cffffd200/fv groups|r finds a group, |cffffd200/fv tp %s|r takes you close to him.", place.id) or "")

  if useful then
    FF.Sound()
  end
end

local function TellDead(place)
  local state, seconds, slack = FF.BossState(place.id)
  local round = Last(place.id)

  if FF.db.bossnews then
    FF.Say("%s is dead%s.%s", place.name, round[5] > VAGUE and ", somebody found his body" or "", state == "back"
      and format(" Back %s %s.", slack > VAGUE and "within" or "in about", Span(seconds)) or "")
  end
end

-- Takes in a round that somebody else sent. Returns the boss, and whether the sender knows all that I know about this round.
local function Take(packed, now)
  local place = FF.PlaceNumbered(FF.Number(packed, 1, 1))
  local killed, back, gone, seen = UnpackAge(packed, 2, now), UnpackAge(packed, 7, now), UnpackAge(packed, 10, now),
    UnpackAge(packed, 13, now)
  local slack, health = FF.Number(packed, 5, 2) * STEP, FF.Number(packed, 16, 1)

  if not place or (killed or back or gone or seen or now) < now - OLDEST or killed and back and back - killed < SAME - STEP
    or slack > 2 * BODY then
    return nil
  end

  if sub(packed, 17) ~= NOTHING then
    local spot = FF.Number(packed, 17, 5)

    FF.FoundPlace(place, floor(spot / 2 ^ 14) / 100, spot % 2 ^ 14 / 100, NEAR, true)
  end

  if not byName[place.name] then
    return place, true
  end

  if killed then
    Killed(place.id, killed, slack)
  end

  if back then
    Met(place.id, back)
  end

  if seen then
    Met(place.id, seen, health > 0 and min(100, floor((health - 1) / 0.6 + 0.5)) or nil)
  end

  if gone then
    Missed(place.id, gone)
  end

  Settle(List(place.id))

  local mine = Last(place.id)

  shared[place.id] = { mine and mine[4] or 0, mine and mine[3] or 0 }

  return place, not mine or abs((mine[1] or 0) - (killed or 0)) <= SAME and mine[5] >= slack - STEP
    and (not mine[2] or back and back - mine[2] < SAME) and (not mine[4] or seen and mine[4] - seen < STALE)
end

-- telling the others

local function Report(place, delay)
  waiting[place.id] = waiting[place.id] or GetTime() + random() * delay
end

-- what the line about him says, in words
local function News(place)
  local state = FF.BossState(place.id)
  local round = Last(place.id)

  if not state then
    return "stands at " .. FF.Where(place)
  elseif state == "there" then
    return "is up" .. Wounded(round)
  end

  return round[3] and "isn't back yet" or "is dead"
end

local function SendWaiting()
  for id, at in pairs(waiting) do
    if GetTime() >= at and not FF.Away() then
      local place, round = FF.PlaceById(id), Last(id)

      waiting[id] = nil
      shared[id] = { round and round[4] or 0, round and round[3] or 0 }

      if FF.db.bossnews then
        FF.Say("told everybody with the addon: %s %s.", place.name, News(place))
      end

      -- the ages are those of the moment when it goes out
      FF.Line(function()
        return format("%s boss;%s;?", FF.TAG, FF.Seal(PackRound(place, Last(id) or {}, Now())))
      end)
    end
  end
end

FF.said.boss = function(rest)
  local packed = FF.Unseal(rest)

  if not packed or #packed ~= SIZE then
    return
  end

  local named = FF.PlaceNumbered(FF.Number(packed, 1, 1))
  local last = named and Last(named.id)
  local before, since = nil, nil

  if named then
    before, since = FF.BossState(named.id)
  end

  local place, same = Take(packed, Now())

  if not place then
    return
  end

  if same then
    waiting[place.id] = nil  -- somebody else was faster
  end

  local state, seconds = FF.BossState(place.id)

  if state == "there" and seconds < STALE and (before ~= "there" or since > OLD) then
    TellUp(place)
  elseif state and state ~= "there" and Last(place.id) ~= last and Now() - (Last(place.id)[1] or 0) < STALE then
    -- your group leaves the list when you've seen it yourself. Anybody can say that a boss is dead.
    TellDead(place)
  end
end

-- what a newcomer missed
function FF.GreetBosses(name)
  local list, now = {}, Now()

  for id, all in pairs(rounds) do
    for index = max(1, #all - SENT + 1), #all do
      insert(list, PackRound(FF.PlaceById(id), all[index], now))
    end
  end

  for id in pairs(FF.db.moved) do
    if not Last(id) and FF.PlaceById(id) then
      insert(list, PackRound(FF.PlaceById(id), {}, now))
    end
  end

  for first = 1, #list, PER_WHISPER do
    FF.Whisper(name, "times;" .. concat(list, "", first, min(first + PER_WHISPER - 1, #list)))
  end
end

FF.private.times = function(rest)
  if find(rest, "[^%w+/]") or #rest % SIZE ~= 0 then
    return
  end

  for at = 1, #rest, SIZE do
    Take(sub(rest, at, at + SIZE - 1), Now())
  end
end

-- what you see yourself

local function SawKill(place)
  lying[place.id] = true
  offered[place.id] = nil

  if Killed(place.id, Now(), 0) then
    -- the one who leads tells it, the others only if he doesn't
    Report(place, (IsRaidLeader() or IsPartyLeader()) and 1 or 8)
    FF.GroupKill(place)
  end
end

-- he isn't back yet: worth a line now and then
local function TellMissed(place)
  local round = Last(place.id)

  if round and round[3] and round[3] - (shared[place.id] and shared[place.id][2] or 0) > STALE then
    Report(place, 5)
  end
end

local function SawBody(place)
  lying[place.id] = true
  offered[place.id] = nil

  if Found(place.id, Now()) then
    Report(place, 3)
    FF.GroupKill(place)
  else
    TellMissed(place)
  end
end

-- the boss of this zone, or nil
local function Here()
  for _, place in pairs(byName) do
    if place.zone == FF.zone then
      return place
    end
  end

  return nil
end

-- with a unit it's him that you or your group has targeted, or whom the mouse points at
local function SawAlive(place, unit, health)
  local round = Last(place.id)

  -- the combat log still names him for a while after his death
  if round and round[1] and Now() - round[1] < SAME then
    return
  end

  lying[place.id] = nil

  local first = Met(place.id, Now(), health)
  local fresh = Now() - (shared[place.id] and shared[place.id][1] or 0) > STALE
  local x, y, _, m = FF.Here()

  -- where he stands: next to you, and nobody has pulled him yet
  if unit and x and (place.rough or place.heard) and not UnitAffectingCombat(unit) and CheckInteractDistance(unit, 4)
    and FF.Inside(place.zone, m, x, y) then
    local px, py = FF.Percent(place.zone, x, y)

    fresh = FF.FoundPlace(place, px, py, NEAR) or fresh
  end

  -- in a raid many see him at the same time
  if first or fresh then
    Report(place, 3 + GetNumRaidMembers() / 8)
  end
end

-- somebody learned where the merchant stands
function FF.TellPlace(place)
  Report(place, 5)
end

-- The boss that this unit is, or nil. Players and pets can have his name as well, and the game has a Greench of its own, level 36, at
-- the same place. And the game may spell a boss differently than Ebonhold's changelog: a world boss in his zone with the right word in
-- his name is him, and from then on that's his name.
local function Which(unit)
  local name = UnitExists(unit) and not UnitPlayerControlled(unit) and UnitName(unit)
  local place = name and byName[name]

  if place then
    local level = UnitLevel(unit)
    local right = level < 0 or level >= LEVEL

    checked[UnitGUID(unit) or ""] = right

    return right and place or nil
  end

  place = name and Here()

  if place and find(name, place.word, 1, true) and UnitClassification(unit) == "worldboss" then
    byName[name] = place
    FF.Rename(place, name)

    return place
  end

  return nil
end

-- a boss you, the mouse or somebody in your group has on target: alive with any health, or dead with none
local function Look(unit)
  local place = Which(unit)

  if not place then
    return false
  end

  local most = UnitHealthMax(unit) or 0

  if UnitIsDead(unit) or most > 0 and UnitHealth(unit) == 0 then
    SawBody(place)
  else
    SawAlive(place, unit, most > 0 and floor(UnitHealth(unit) / most * 100 + 0.5) or nil)
  end

  return true
end

-- Name plates: the game doesn't tell addons whose they are, but they are frames, so the name on them can be read, and how full the bar
-- is. Only the living have one.

local function IsPlatePicture(region)
  local picture = region and region:GetObjectType() == "Texture" and region:GetTexture()

  picture = type(picture) == "string" and lower(picture) or ""

  return find(picture, "nameplate%-border") or find(picture, "targetingframe%-flash")
end

local function AddPlates(from, ...)
  for index = from, select("#", ...) do
    local frame = select(index, ...)

    if not frame:GetName() then
      local one, two, _, _, _, _, name, level, skull = frame:GetRegions()

      if (IsPlatePicture(one) or IsPlatePicture(two)) and skull and name:GetObjectType() == "FontString" then
        insert(plates, { frame, name, level, skull, (frame:GetChildren()) })
      end
    end
  end
end

local function ReadPlates(place)
  local count = WorldFrame:GetNumChildren()

  if count > children then
    AddPlates(children + 1, WorldFrame:GetChildren())
    children = count
  end

  for _, plate in ipairs(plates) do
    if plate[1]:IsShown() and plate[2]:GetText() == place.name
      and (plate[4]:IsShown() or (tonumber(plate[3]:GetText() or "") or 0) >= LEVEL) then
      local bar = plate[5]
      local most = bar and bar:GetObjectType() == "StatusBar" and select(2, bar:GetMinMaxValues()) or 0

      SawAlive(place, nil, most > 0 and floor(bar:GetValue() / most * 100 + 0.5) or nil)

      return true
    end
  end

  return false
end

local events = {}

function events.PLAYER_TARGET_CHANGED()
  Look("target")
end

function events.UPDATE_MOUSEOVER_UNIT()
  Look("mouseover")
end

-- the boss with that name in the combat log, or nil: an NPC, and not one that turned out to be somebody else
local function Logged(name, id)
  local place = byName[name or ""]

  if place and find(id or "", "^0xF1[35]") and checked[id] ~= false and (checked[id] or not place.twin) then
    return place
  end

  return nil
end

-- comes hundreds of times a second in a raid, so as little as possible happens here
function events.COMBAT_LOG_EVENT_UNFILTERED(_, event, sourceId, source, _, destId, dest)
  if event == "UNIT_DIED" then
    local place = Logged(dest, destId)

    if place then
      SawKill(place)
    end
  elseif GetTime() >= nextLog then
    local place = Logged(source, sourceId) or Logged(dest, destId)

    if place then
      nextLog = GetTime() + LOOK
      SawAlive(place)
    end
  end
end

-- Whoever yells is alive, and that can be heard from further away than anybody can be targeted. Not where somebody else has his name.
local function Yell(_, name)
  local place = byName[name or ""]

  if place and place == Here() and not place.twin then
    SawAlive(place)
  end
end

events.CHAT_MSG_MONSTER_YELL, events.CHAT_MSG_MONSTER_SAY, events.CHAT_MSG_RAID_BOSS_EMOTE = Yell, Yell, Yell

-- 30 Frostflakes in your bags mean that he has just died, in case nothing else said so
function FF.LootedBoss(place)
  local round = Last(place.id)

  if not (round and round[1] and Now() - round[1] < STALE) then
    SawKill(place)
  end
end

-- whether there was news about him just now, so that nobody has to look
function FF.BossKnown(place)
  local round = Last(place.id)

  return round ~= nil and Now() - max(round[1] or 0, round[3] or 0, round[4] or 0) <= KNOWN
end

-- Nobody has him on target and there is no name plate. The game can tell that somebody with his name is around, though not whether he
-- is alive. So you get a button to target him, and then everybody knows. Not for a body that you know of, though: only once it was
-- gone in between, or when he should be back. And when nobody is there, you stand right at his place and are in Normal, that is news as
-- well. The addon only asks the game while the answer matters: some addons that collect errors note every time that he is there.
local function Search(place)
  local x, y, _, m = FF.Here()
  local round, now = Last(place.id), GetTime()
  local state, _, slack = FF.BossState(place.id)
  local curious = FF.db.bossnews and not FF.BossKnown(place) and not (state == "back" and slack <= VAGUE)
    and (lying[place.id] or now - (offered[place.id] or -OFFER) >= OFFER)
  local missing = round and round[1] and not round[2] and x and m == place.m and FF.Yards(place, x, y) <= STAND and not place.rough
    and not IsFlying() and FF.Tier() == 1

  if not missing then
    looks = 0
  end

  if FF.Tier() and FF.Tier() ~= 1 or not curious and not missing or now < nextSearch then
    return
  end

  if FF.IsClose(place.name) then
    looks, nextSearch = 0, now + REST

    if curious and not lying[place.id] and FF.OfferTarget(place) then
      offered[place.id] = now
    end

    return
  end

  lying[place.id] = nil

  if missing then
    looks = looks + 1
  end

  if looks >= LOOKS then
    looks = 0

    if Missed(place.id, Now()) then
      TellMissed(place)
    end
  end
end

-- once a second, see Core.lua
function FF.BossTick()
  local place = Here()

  SendWaiting()

  if place then
    local raid = GetNumRaidMembers()
    local found = false

    for _, unit in ipairs(UNITS) do
      found = found or Look(unit)
    end

    -- whom the others in your group fight
    for index = 1, raid > 0 and raid or GetNumPartyMembers() do
      found = found or Look((raid > 0 and "raid" or "party") .. index .. "target")
    end

    if not found and not ReadPlates(place) and not InCombatLockdown() then
      Search(place)
    end
  end

  for _, boss in pairs(byName) do
    local state, seconds = FF.BossState(boss.id)
    local kill = state == "back" and seconds <= SOON and Last(boss.id)[1]

    if kill and told[boss.id] ~= kill then
      told[boss.id] = kill

      if FF.db.bossnews and Useful(boss) then
        FF.Say("%s should be back in about %s: %s. A prediction, from how long it took before.", boss.name, Span(seconds),
          FF.Where(boss))
      end
    end
  end
end

-- the combat log only matters where there is a boss
function FF.BossZone()
  local frame = FF.bossFrame

  if frame and Here() then
    frame:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  elseif frame then
    frame:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
  end
end

function FF.StartBosses(places)
  local realm = GetRealmName()
  local now = Now()

  nextSearch = GetTime() + START

  FF.db.bosses[realm] = FF.db.bosses[realm] or {}
  rounds = FF.db.bosses[realm]

  for _, place in ipairs(places) do
    byName[place.name] = place
  end

  for id, list in pairs(rounds) do
    for index = #list, 1, -1 do
      local at = list[index][1] or list[index][4] or 0

      list[index][5] = list[index][5] or 0

      -- from another year, or a computer whose clock was wrong
      if at < now - OLDEST or at > now + SAME then
        remove(list, index)
      end
    end

    if not list[1] or not FF.PlaceById(id) then
      rounds[id] = nil
    end
  end

  local frame = CreateFrame("Frame")

  -- the combat log comes and goes, see FF.BossZone
  for event in pairs(events) do
    if event ~= "COMBAT_LOG_EVENT_UNFILTERED" then
      frame:RegisterEvent(event)
    end
  end

  frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
  end)
  FF.bossFrame = frame
  FF.BossZone()
end
