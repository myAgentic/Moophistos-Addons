-- Dungeons, raids and Torment on the call board. The daily and weekly contracts for dungeons and raids are taken by themselves, and again as long as their tally isn't full. There's always room left in your
-- quest log for other contracts. What's done is turned in by Board.lua, and what you leave a dungeon with unfinished is given up by Leave.lua, and then only taken again when you go there once more, or
-- tomorrow.
--
-- When: whoever has a call board in the Toolbelt gets a dungeon's contracts once he's in that dungeon, and not a moment before. Everybody else has to take them at a board, before he goes in, and there it's
-- all that fit his level. Those for raids come at level 80, anywhere with the Toolbelt's. In a dungeon or a raid only those for this very place are taken, all others wait until you're out.
--
-- What works once for your whole account is another matter, whichever character does it. So that's never taken without a question. The one for the Torment contracts only names those that
-- you can finish where you are, on the Torment that you play.

local _, BN = ...

local max, min = math.max, math.min
local find, format, lower, match = string.find, string.format, string.lower, string.match

local DUNGEON, RAID, OTHER, TORMENT = 1, 2, 6, 7        -- the board's kinds
local ONCE = 2                          -- what it calls something that works once for an account
local TOP = 80
local LOOK = 2                          -- seconds between two looks
local NAMES = 8                         -- so many names fit into the question
local AGAIN = 20 * 3600                 -- so long a No counts for the same place and the same Torment
local ROOM = 10                         -- places in your quest log that stay free for everything else
local MOST = 8                          -- so many of them can be raids, the others are for dungeons
local LEFT = 20 * 3600                  -- so long one that you've left a dungeon with isn't taken again just like that
local WORTH = 40                        -- a contract with fewer points than this isn't worth a question here

local Raids = {}

BN.Raids = Raids

local asking                            -- what the question that's open is about
local dismiss                           -- and what a No to it does, when it's more than usual
local calm = 0                          -- since login or a loading screen: things have to settle first

-- can it be taken by this character, and may it?
local function Open(one)
  return BN.State(one) == BN.FREE and (one.cost or 0) == 0 and not BN.me.off[one.questId] and not BN.Queued(one.questId) and not BN.Refused(one.questId)
    and (BN.Under(BN.me, "noOnce")["raid" .. one.questId] or 0) <= time() and min(TOP, max(one.minLevel or 0, one.level or 0)) <= UnitLevel("player")
end

-- does it work only once for the whole account?
function BN.OnlyOnce(one)
  return one.category == TORMENT or (one.cadence or 0) == ONCE
end

-- which Torment a contract asks for: "The Nexus in Torment III" is 3
function BN.TormentOf(one)
  local text = format("%s %s", one.title or "", one.objectives or "")

  return MooLadder.FromRoman(match(text, "Torment ([IVXLC]+)")) or tonumber(match(text, "Torment (%d+)"))
end

-- is this Torment open to your account? nil when nobody knows
local function Unlocked(torment)
  return BN.Call(BN.Part("HardmodeService", "IsTierUnlocked"), torment + 1)
end

-- the raid that you're in: its name, or nil
function BN.InRaid()
  local inside, kind = IsInInstance()

  return inside and kind == "raid" and (GetInstanceInfo()) or nil
end

local function ByPay(a, b)
  if (a.ashes or 0) ~= (b.ashes or 0) then
    return (a.ashes or 0) > (b.ashes or 0)
  end

  return a.questId < b.questId
end

-- Is now the time for a contract? In a dungeon or a raid only for those of this very place. Outside not for those of dungeons, as long as the Toolbelt has a board that one can use in there.
local function Here(one)
  if not IsInInstance() then
    return one.category ~= DUNGEON or not BN.Owns("callboard")
  end

  local raid, dungeon = BN.InRaid(), BN.InDungeon()

  return raid and BN.Mentions(format("%s %s", one.title or "", one.objectives or ""), raid) or dungeon and BN.Level.About(one, dungeon) or BN.WantsBoss(one)
end

-- not given up lately, by you or because you've left the dungeon
local function Fresh(one)
  return (BN.Under(BN.me, "left")[one.questId] or 0) + LEFT < time()
end

-- the daily and weekly ones for raids that could be taken right now, the ones that pay most first
function Raids.Open()
  local board, list = BN.Board(), {}

  for _, one in ipairs(board and board.quests or {}) do
    if one.category == RAID and not BN.OnlyOnce(one) and Open(one) and Fresh(one) and Here(one) then
      list[#list + 1] = one
    end
  end

  table.sort(list, ByPay)

  return list
end

-- The same for dungeons, and for running the dungeon finder, which count in each of them. Not those that pay too little because you've outgrown them.
function Raids.Dungeons()
  local board, here, list = BN.Board(), BN.InDungeon(), {}
  local any = here or not BN.Owns("callboard")

  for _, one in ipairs(board and board.quests or {}) do
    local text = one.category == OTHER and lower(format("%s %s", one.title or "", one.objectives or "")) or ""
    local fits = one.category == DUNGEON or find(text, "dungeon finder", 1, true) or find(text, "random dungeon", 1, true)

    if fits and not BN.OnlyOnce(one) and (one.payPct or 100) >= BN.opt.outgrown and Open(one) and (Fresh(one) or here and Here(one)) and (one.category == OTHER and any or one.category ~= OTHER and Here(one)) then
      list[#list + 1] = one
    end
  end

  table.sort(list, ByPay)

  return list
end

-- Those that work once for your account and have nothing to do with a Torment, as far as now is the time for them
function Raids.Single()
  local board, list = BN.Board(), {}

  for _, one in ipairs(board and board.quests or {}) do
    if one.category ~= TORMENT and BN.OnlyOnce(one) and Open(one) and Here(one) then
      list[#list + 1] = one
    end
  end

  table.sort(list, ByPay)

  return list
end

-- Where you are, for the Torment contracts: { name, names, raid, north }. Outside of everything it's the dungeon that the guide sends you to.
local function Place()
  local raid = BN.InRaid()

  if raid then
    return { name = raid, raid = true, inside = true }
  end

  local here = BN.InDungeon()
  local dungeon = here or BN.Level.On() and BN.Healer.Taken() and BN.Healer.Dungeon(BN.Healer.Taken())

  return dungeon and { name = dungeon.name, names = dungeon.names, north = dungeon.age == 2, inside = here ~= nil } or nil
end

-- How well a Torment contract fits here: 100 for this very place, less for those that count anywhere, 0 for other places
local function Points(one, place)
  local text = lower(format("%s %s", one.title or "", one.objectives or ""))
  local count = tonumber(match(one.title or "", "^(%d+) ")) or find(text, "trio", 1, true) and 3 or find(text, "raid night", 1, true) and 5 or 1
  local anyRaid = find(text, "raid boss", 1, true) or find(text, "raid night", 1, true)
  local anyNorth = find(text, "northrend dungeon", 1, true) or find(text, "northrend trio", 1, true)

  if anyRaid or anyNorth then
    if place and (anyRaid and not place.raid or anyNorth and not place.north) then
      return 0
    end

    return (place and 90 or 60) - min(45, count)
  elseif not place then
    return 0
  end

  if BN.Plain(match(one.title or "", "^(.-) in Torment") or "") == BN.Plain(place.name) then
    return 100
  end

  return not place.raid and BN.Level.About(one, place) and 100 or 0
end

-- The Torment contracts that you can finish here on your Torment, the best ones first. And your Torment.
function Raids.Once()
  local torment = BN.Healer.Torment() or 0
  local board, place, list = BN.Board(), Place(), {}

  if UnitLevel("player") < TOP or torment < 1 then
    return list, torment, place
  end

  for _, one in ipairs(board and board.quests or {}) do
    local asks = one.category == TORMENT and BN.TormentOf(one)

    if asks and asks <= torment and Open(one) and Unlocked(asks) ~= false then
      local points = Points(one, place)

      if points >= WORTH then
        list[#list + 1] = { one = one, points = points, asks = asks }
      end
    end
  end

  table.sort(list, function(a, b)
    if a.points ~= b.points then
      return a.points > b.points
    elseif a.asks ~= b.asks then
      return a.asks > b.asks
    end

    return a.one.questId < b.one.questId
  end)

  return list, torment, place
end

local function TakeDaily()
  local list, most = {}, MOST
  local log, board = BN.Quests(), BN.Board()

  -- those that are on their way count, too, or a quick look in between takes one too many
  for _, one in ipairs(board and board.quests or {}) do
    if one.category == RAID and (log[one.questId] or BN.State(one) == BN.TAKEN or BN.Queued(one.questId) == "accept") then
      most = most - 1
    end
  end

  for index, one in ipairs(BN.Does("raids") and UnitLevel("player") >= TOP and Raids.Open() or {}) do
    list[#list + 1] = index <= most and one or nil
  end

  for _, one in ipairs(BN.Does("dungeons") and Raids.Dungeons() or {}) do
    list[#list + 1] = one
  end

  local free, some = BN.MAX_QUESTS - BN.QuestCount() - ROOM, false

  for _, one in ipairs(list) do
    if free <= 0 then
      break
    elseif BN.Queue("accept", one.questId) then
      free, some = free - 1, true
    end
  end

  return some
end

-- a No to the question, or Escape
local function NotNow(key)
  asking, dismiss = nil, nil
  BN.Under(BN.me, "noOnce")[key] = time() + AGAIN
  BN.Say("Not now. I ask again tomorrow. The settings have a tick for these questions.")
end

-- the question for those that have nothing to do with a Torment. Returns whether it's open now.
local function AskSingle()
  local list, no = {}, BN.Under(BN.me, "noOnce")

  for _, one in ipairs(Raids.Single()) do
    list[#list + 1] = (no["single" .. one.questId] or 0) <= time() and one or nil
  end

  local free = min(BN.MAX_QUESTS - BN.QuestCount(), #list)

  if free <= 0 then
    return false
  end

  local names = {}

  for index = 1, min(NAMES, #list) do
    names[index] = list[index].title
  end

  local function No()
    for _, one in ipairs(list) do
      no["single" .. one.questId] = time() + AGAIN
    end

    NotNow("single")
  end

  asking, dismiss = "single", No
  BN.UI.Ask("Once per account", format("The call board has %s that can be done once for your whole account, with one character only:\n\n%s%s\n\nTake %s with this one?", BN.Plural(#list, "contract"),
    table.concat(names, "\n"), #list > #names and format("\nand %d more", #list - #names) or "", free == 1 and "it" or free < #list and format("%d of them (your quest log has no room for more)", free)
    or "them"), format("Take %s", free == 1 and "it" or free .. " of them"), function()
    asking, dismiss = nil, nil
    BN.AllowBoard()

    for index = 1, free do
      BN.Queue("accept", list[index].questId, true)
    end
  end, "Not now", nil, No)

  return true
end

local function Ask()
  local list, torment, place = Raids.Once()
  local free = min(BN.MAX_QUESTS - BN.QuestCount(), #list)

  if free <= 0 then
    return
  end

  local key = format("%s:%d", place and place.name or "board", torment)
  local no = BN.Under(BN.me, "noOnce")

  if (no[key] or 0) > time() then
    return
  end

  local names = {}

  for index = 1, min(NAMES, free) do
    names[index] = list[index].one.title
  end

  asking = key
  BN.UI.Ask("Torment contracts: once per account", format("%s on %s:\n\n%s%s\n\nEach of them can be done once for your whole account, with one character only. Take %s with this one?", place
    and format("The call board has %s for %s", BN.Plural(#list, "contract"), place.name) or format("The call board has %s that you can do", BN.Plural(#list, "contract")), BN.TormentName(
    torment), table.concat(names, "\n"), #list > #names and format("\nand %d more", #list - #names) or "", free == 1 and "it" or free < #list and format("%d of them (your quest log has "
    .. "no room for more)", free) or "them"), format("Take %s", free == 1 and "it" or free .. " of them"), function()
      asking = nil
      BN.AllowBoard()

      for index = 1, free do
        BN.Queue("accept", list[index].one.questId, true)
      end
    end, "Not now", nil, function() NotNow(key) end)
end

local function Look()
  local can = BN.CanBoard()

  -- somebody has closed the question with Escape
  if asking and not BN.UI.Asking() then
    if dismiss then
      dismiss()
    else
      NotNow(asking)
    end
  end

  if not can or asking or GetTime() - calm < 6 or BN.Finder.On() and IsInInstance() or BN.BoardBusy() or UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or BN.GuideOpen() or BN.opt.first then
    return
  elseif TakeDaily() then
    return
  elseif BN.Does("once") and not BN.UI.Asking() and not AskSingle() then
    Ask()
  end
end

BN.On("PLAYER_ENTERING_WORLD", function() calm = GetTime() end)

BN.Start(function()
  local left = BN.Under(BN.me, "left")

  for id, at in pairs(left) do
    left[id] = at + LEFT > time() and at or nil
  end

  calm = GetTime()
  BN.Every(LOOK, function() BN.Safe(Look) end)
end)
