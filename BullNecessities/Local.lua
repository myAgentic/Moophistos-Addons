-- "Pick up local quests": everything that the call board has for the zone where you are, with one click, one key or one macro, and by itself with a tick. A player's wish, who levels one character after the
-- other out in the world. In a dungeon or a raid it's what the board has for that one. What you've taken the tick off on the page Moo's Routes stays on the board, and so does what costs gold or works only
-- once per account.

local _, BN = ...

local format = string.format

local SETTLED = 6                       -- seconds on the ground in a zone until it's more than a place that you fly over
local AGAIN = 12                        -- seconds until it looks there once more
local DAY = 20 * 3600                   -- so long something that you've given up doesn't come back by itself
local ROOM = 36                         -- macros for all characters

local Local = {}

BN.Local = Local

-- What the board has for here: a list of { one, state }, and what the place is called
local function Here()
  local raid, dungeon = BN.InRaid(), BN.InDungeon()
  local list = {}

  if raid or dungeon then
    for _, one in ipairs(raid and BN.Raids.Open() or BN.Raids.Dungeons()) do
      list[#list + 1] = { one = one, state = BN.State(one) }
    end

    return list, raid or dungeon.name
  end

  for _, item in ipairs(BN.zone and BN.Routes.List(BN.zone) or {}) do
    if item.wanted and item.fits and item.left > 0 then
      list[#list + 1] = item
    end
  end

  return list, BN.zone and BN.zone.name or nil
end

-- how many are waiting on the board, and how many you have already: for the button
function Local.Count()
  local free, taken = 0, 0

  for _, item in ipairs((Here())) do
    free = free + (item.state == BN.FREE and not BN.Refused(item.one.questId) and 1 or 0)
    taken = taken + ((item.state == BN.TAKEN or item.state == BN.DONE) and 1 or 0)
  end

  return free, taken
end

-- the way to a board, for whoever has none in the Toolbelt
local function NoBoard()
  local spot, stone = BN.NextBoard()

  if spot then
    -- the hand only goes there when it has nothing else to do
    local free = not BN.Mode()

    if free then
      BN.Lead.Begin(BN.ToBoard(spot, stone), "Call board")
    end

    BN.Say("That works next to a call board, or anywhere with the Toolbelt's. The next one is at %s%s.%s", BN.Where(spot), stone and ", close to the waystone " .. stone.short or "", free and " I show you the way." or "")
  else
    BN.Say("That works next to a call board, or anywhere with the Toolbelt's. I don't know one yet: open any one once, and I remember where it stands.")
  end
end

-- Turns in what's done and takes what's free. quiet: by itself, so nothing is said when there's nothing to do. Returns how many it takes.
function Local.Pick(quiet)
  local list, place = Here()

  if not BN.CanBoard() then
    if not quiet then
      NoBoard()
    end

    return 0
  elseif not BN.Board() then
    BN.AskBoard(true)

    if not quiet then
      BN.Say("I'm asking the call board. Try it again in a moment.")
    end

    return 0
  end

  -- your click: what you've said no to counts again
  if not quiet then
    BN.AllowBoard()
  end

  for _, one in ipairs(BN.Finished()) do
    BN.Queue("claim", one.questId, not quiet)
  end

  local left = BN.Under(BN.me, "left")
  local room, count, more, have = BN.Room(0), 0, 0, 0

  for _, item in ipairs(list) do
    local id = item.one.questId

    if item.state ~= BN.FREE then
      have = have + (item.state == BN.OVER and 0 or 1)
    elseif BN.Queued(id) == "accept" then
      count = count + 1
    elseif not (quiet and (left[id] or 0) + DAY > time()) and not BN.Refused(id) then
      if room <= 0 then
        more = more + 1
      elseif BN.Queue("accept", id, not quiet) then
        room, count = room - 1, count + 1
      end
    end
  end

  if count > 0 then
    BN.Say("Picking up %s of %s%s.", BN.Plural(count, "contract"), place, more > 0 and format(". Your quest log has no room for %d more", more) or "")
  elseif quiet then
    return 0
  elseif more > 0 then
    BN.Say("Your quest log is full. %s still has %s for you.", place, BN.Plural(more, "contract"))
  elseif have > 0 then
    BN.Say("You have everything of %s already.", place)
  else
    local best = not IsInInstance() and BN.Routes.Zones("ashes")[1]

    BN.Say("The board has nothing for %s right now.%s", place or "this place", best and format(" Most ashes are in %s.", best.zone.name) or "")
  end

  return count
end

-- A macro for an action bar, made once and put on the cursor. icon: a part of its picture's name.
function BN.PutMacro(name, body, icon)
  if UnitAffectingCombat("player") then
    BN.HeadLine(BN.UI.EMBER .. BN.Tongue("Not in a fight.") .. "|r")
    return
  end

  local index = GetMacroIndexByName(name)

  if index == 0 then
    local all, own = GetNumMacros()

    if all >= ROOM and own >= 18 then
      BN.Say("There's no room for another macro. Delete one with /macro, and try again.")
      return
    end

    local picture = 1

    for number = 1, GetNumMacroIcons() or 0 do
      if string.find(string.lower(GetMacroIconInfo(number) or ""), icon, 1, true) then
        picture = number
        break
      end
    end

    index = CreateMacro(name, picture, body, all >= ROOM and 1 or nil)
  end

  if index and index ~= 0 then
    PickupMacro(index)
  end
end

function Local.Macro()
  BN.PutMacro("Moo Quests", "/bull local", "inv_misc_note_01")
end

-- By itself: once you're on the ground in a zone, and nothing else goes on

local since, zone, looked

BN.Start(function()
  BN.Every(2, function()
    if not BN.Does("localquests") then
      return
    end

    local now, here = GetTime(), BN.InRaid() or IsInInstance() and "dungeon" or BN.zone

    if here ~= zone or IsFlying() or UnitOnTaxi("player") then
      zone, since, looked = here, now, nil
    elseif here and now - since >= SETTLED and (not looked or now - looked >= AGAIN) and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") and not BN.BoardBusy() and BN.CanBoard() then
      looked = now
      Local.Pick(true)
    end
  end)
end)
