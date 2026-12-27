-- The Hero's Call Board: what is on it, how often each contract can still be done, and turning in and taking, one after the other.
--
-- Ebonhold's own addon has the board's contracts, and the server only answers next to a board, or anywhere when you own the Toolbelt's Call
-- Board. A contract that has been turned in can be taken again until its tally is full: 1/7 means six more times.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format = string.format

local FREE, TAKEN, DONE, OVER = 0, 1, 2, 3
local NEAR, CLOSE = 8, 3                -- yards from a board, and as close as you can get to where somebody has opened it
local SURE = 60                         -- a board that's still there after so many seconds is a real one. The shop has a spell that puts one anywhere for half a minute.
local MOST = 300                        -- boards that are remembered
local SPARE = 5                         -- places in your quest log that stay free
local GONE = 30 * 86400                 -- so long a place without a board is remembered, too, so that nobody brings it back
local GAP = 0.7                         -- seconds between two requests
local LOST = 10                         -- so long without an answer, and it's lost
local STALE = 4                         -- so long we wait for the new board after a yes, at most
local FRESH = 90                        -- seconds until the board is asked for again
local CALM = 3                          -- seconds to say no before something is turned in or taken
local GRACE = 12                        -- seconds after turning one in, in which taking the same one again needs no other bar
local LATER = 300                       -- seconds until something that you've said no to is offered again
local THINGS = 8                        -- seconds to say no when turning in takes something out of your bags
local TODAY = 20 * 3600                 -- so long a No to a raid contract counts

BN.BOARD_NAMES = { ["Hero's Call Board"] = true, ["Objectives Board"] = true }
BN.KINDS = { [1] = "Dungeon", [2] = "Raid", [3] = "Open world", [4] = "Profession", [6] = "Other", [7] = "Torment", [8] = "Frostveil" }
BN.CADENCE = { [0] = "day", [1] = "week", [2] = "once" }

local byId, byIdFrom = {}, nil
local queue = {}                        -- { op = "claim" or "accept", id, ok = you've let its bar run down, or clicked for it yourself }
local follows = {}                      -- what has just been turned in may be taken again without a word: number -> until when
local waiting                           -- the request that has no answer yet
local spokeAt = 0
local askedAt = -FRESH
local listening
local pauseTil = -99                    -- the server said that there's no board here, so we leave it alone until then
local pauses = 0                        -- how often in a row it has said that
local changedAt                         -- when the server last changed something. The board that we have may be older.
local quiet = {}                        -- contracts that the server didn't give: number -> { until when, why }
local earned = { ashes = 0, count = 0, caches = 0, shards = 0 }
local alone = 0                         -- until when nothing is turned in all at once, because the board didn't want that
local talking                           -- where the board's window was opened, as long as it's open: { map, x, y }

BN.earned = earned

function BN.Board()
  return BN.Part("Callboard", "board")
end

function BN.Contract(id)
  local board = BN.Board()

  if not board then
    return nil
  end

  if byIdFrom ~= board then
    byId, byIdFrom = {}, board

    for _, one in ipairs(board.quests or {}) do
      byId[one.questId] = one
    end
  end

  return byId[id]
end

-- "Collect 40 Icethorn." is what a contract for a profession says: 40, "Icethorn". The item that the board sends along is what it pays.
function BN.Asks(one)
  local count, name = string.match(one.objectives or "", "^%a+ (%d+) (.-)%.?%s*$")

  if one.category == 4 and count then
    return tonumber(count), name
  end
end

-- Its state. The quest log knows that something is done before the board does.
function BN.State(one)
  local quest = BN.Quest(one.questId)

  if one.state == TAKEN and quest and quest.done then
    return DONE
  elseif one.state == FREE and quest then
    return quest.done and DONE or TAKEN
  end

  return one.state
end

BN.FREE, BN.TAKEN, BN.DONE, BN.OVER = FREE, TAKEN, DONE, OVER

-- Contracts that are done and can be turned in: all of them, wherever they're from and however much they still pay, because waiting only makes that
-- less. Not the ones that take gold.
function BN.Finished()
  local board, list = BN.Board(), {}

  for _, one in ipairs(board and board.quests or {}) do
    if one.state ~= OVER and BN.State(one) == DONE and (one.cost or 0) == 0 then
      list[#list + 1] = one
    end
  end

  return list
end

-- how many more times it can be done, with the one that you're at
function BN.Left(one)
  return max(0, (one.max or 1) - (one.done or 0))
end

function BN.AskBoard(now)
  if not now and GetTime() - askedAt < 3 then
    return
  end

  askedAt = GetTime()
  BN.Call(BN.Part("Callboard", "Request"))
end

-- where boards stand

function BN.BoardNear(map, x, y)
  local best, bestFar

  for _, board in pairs(BN.db.boards) do
    if board.map == map then
      local far = BN.Yards(x, y, board.x, board.y)

      if not best or far < bestFar then
        best, bestFar = board, far
      end
    end
  end

  return best, bestFar
end

-- Remembers a board. by: who has told us, or nil when you've opened it yourself. Returns its place in the list, or nil when it isn't wanted.
function BN.AddBoard(map, x, y, by)
  local known, far = BN.BoardNear(map, x, y)

  if known and far < 25 then
    return known
  end

  local count = 0

  for _ in pairs(BN.db.boards) do
    count = count + 1
  end

  if by and count >= MOST then
    return nil
  end

  for key, one in pairs(BN.Under(BN.db, "noboards")) do
    if time() - (one.at or 0) > GONE or not by and one.map == map and BN.Yards(x, y, one.x, one.y) < 25 then
      BN.db.noboards[key] = nil
    elseif one.map == map and BN.Yards(x, y, one.x, one.y) < 25 then
      return nil
    end
  end

  local spot = { map = map, x = BN.Round(x), y = BN.Round(y), at = time(), by = by }

  BN.db.boards[format("%d:%d:%d", map, spot.x, spot.y)] = spot
  BN.Changed()

  return spot
end

-- It's still there a minute after you've opened it for the first time, so it's a real one, and the others may know it
local function Seen(board)
  if board and not board.sure and time() - (board.at or 0) > SURE then
    board.sure, board.by = true, nil

    if BN.ShareBoard then
      BN.ShareBoard(board.map, board.x, board.y)
    end
  end
end

-- The server says that there's no board here. Either you're a few yards too far away, or there is none any more.
local function NoBoard()
  local x, y, _, map = BN.Here()
  local board, far

  pauses = pauses + 1
  pauseTil = GetTime() + min(300, 20 * pauses)

  if x and not BN.Owns("callboard") then
    board, far = BN.BoardNear(map, x, y)
  end

  if board and far <= CLOSE then
    for key, one in pairs(BN.db.boards) do
      if one == board then
        BN.db.boards[key] = nil
        BN.Under(BN.db, "noboards")[key] = { map = board.map, x = board.x, y = board.y, at = time() }
      end
    end

    BN.Say("There's no call board here any more, so I forget this place.")
  elseif board and far <= NEAR then
    -- the hand leads you closer
    board.close, pauseTil = true, GetTime() + 2
  end
end

-- The board that you reach first: on foot, or with a waystone next to one. Returns the board, and the waystone when you should take one.
function BN.NextBoard()
  local x, y, _, map = BN.Here()
  local near, far

  if x then
    near, far = BN.BoardNear(map, x, y)
  end

  local best, stone, total

  for _, board in pairs(BN.db.boards) do
    local one, away = BN.StoneNear(board)

    if one and (not total or away < total) then
      best, stone, total = board, one, away
    end
  end

  if near and (not total or far < total + 250) then
    return near
  end

  return best or near, best and stone or nil
end

-- For the hand. A board is remembered where you stood when you opened it. When the server says that's too far, only that very spot is near enough.
function BN.ToBoard(board, stone)
  return { map = board.map, x = board.x, y = board.y, board = true, stone = stone, how = "seen", reach = board.close and CLOSE - 0.5 or nil }
end

-- How contracts can be turned in right now: "here" next to a board, "belt" with the Toolbelt's, or nil
function BN.CanBoard()
  if GetTime() < pauseTil then
    return nil
  elseif BN.Owns("callboard") then
    return "belt"
  end

  local x, y, _, map = BN.Here()

  if not x then
    return nil
  elseif talking and talking[1] == map and BN.Yards(x, y, talking[2], talking[3]) <= NEAR then
    return "here"
  end

  local board, far = BN.BoardNear(map, x, y)

  return board and far <= (board.close and CLOSE or NEAR) and "here" or nil
end

BN.On("GOSSIP_SHOW", function()
  local name = GossipFrameNpcNameText and GossipFrameNpcNameText:GetText() or UnitName("npc")

  if name and BN.BOARD_NAMES[name] then
    local x, y, _, map = BN.Here()

    talking, pauseTil, pauses = x and { map, x, y } or nil, -99, 0

    if x then
      Seen(BN.AddBoard(map, x, y))
    end

    BN.Changed()
  end
end)
BN.On("GOSSIP_CLOSED", function() talking = nil end)

-- Turning in and taking. A bar says what's about to happen, and after that one goes after the other.

function BN.Queued(id)
  if waiting and (waiting.id == id or waiting.ids and waiting.ids[id]) then
    return waiting.op
  end

  for _, one in ipairs(queue) do
    if one.id == id then
      return one.op
    end
  end
end

-- How many more contracts fit into your quest log. A few places stay free for other quests, unless there's no room for a single one otherwise.
function BN.Room(taken)
  local free = BN.MAX_QUESTS - BN.QuestCount()

  free = max(free - SPARE, taken == 0 and min(free, SPARE) or 0)

  if waiting and waiting.op == "accept" then
    free = free - 1
  end

  for _, one in ipairs(queue) do
    free = free - (one.op == "accept" and 1 or 0)
  end

  return free
end

-- After every yes the server sends the whole board again, in many pieces. Until it's here ours still has the old numbers, and asking by them only
-- brings a no.
local function Old()
  local board = BN.Board()

  return changedAt ~= nil and GetTime() - changedAt < STALE and (board and board.receivedAt or 0) < changedAt
end

function BN.BoardBusy()
  return waiting ~= nil or #queue > 0 or Old()
end

-- can we turn in and take right now? false, and what it's waiting for
local function CanWork()
  if UnitIsDeadOrGhost("player") then
    return false, "Waiting until you live again"
  elseif UnitAffectingCombat("player") then
    return false, "Waiting until the fight is over"
  end

  return BN.CanBoard() ~= nil, "Waiting for the call board"
end

-- "Cold Welcome, Finder's Fee and 2 more"
function BN.Titles(list)
  if #list > 2 then
    return format("%s, %s and %d more", list[1].title, list[2].title, #list - 2)
  end

  return list[1].title .. (list[2] and BN.Tongue(" and ") .. list[2].title or "")
end

-- What the bar says: "Turning in 1 board contract", "Cold Welcome, that's 2 of 7". Always a contract of the board, because a Spirit Healer has some, too,
-- and only one at a time. nil when everything in the queue has its yes. things: turning them in takes something out of your bags.
local function Plans()
  local claims, accepts = {}, {}

  for _, one in ipairs(queue) do
    local list = one.op == "claim" and claims or accepts

    if not one.ok then
      list[#list + 1] = BN.Contract(one.id)
    end
  end

  local count = #claims + #accepts
  local things = false

  for _, one in ipairs(claims) do
    things = things or BN.Asks(one) ~= nil
  end

  if count == 0 then
    return nil
  elseif #claims == 1 and #accepts == 0 then
    local done, all = (claims[1].done or 0) + 1, max(1, claims[1].max or 1)
    local need, what = BN.Asks(claims[1])

    return "Turning in 1 board contract", format("%s%s%s", claims[1].title, need and BN.Speak(", for %d %s from your bags", need, what) or all > 1 and
      BN.Speak(", that's %d of %d", done, all) or "", done < all and BN.opt.again and BN.Routes.On() and not need and BN.Tongue(", then again") or ""), things
  elseif #claims == 0 then
    return format("Taking %s", BN.Plural(count, "board contract")), BN.Titles(accepts)
  elseif #accepts == 0 then
    return format("Turning in %s", BN.Plural(count, "board contract")), BN.Titles(claims), things
  end

  return BN.Plural(count, "board contract"), format("turning in %d, taking %d", #claims, #accepts), things
end

local function Announce()
  local text, why, things = Plans()

  if not text then
    BN.StopSoon("board")
    return
  elseif BN.HasSoon("board") then
    BN.SoonText("board", text, why)
    return
  end

  BN.Soon({ key = "board", text = text, why = why, seconds = things and THINGS or CALM, can = CanWork, run = function()
    for _, one in ipairs(queue) do
      one.ok = true
    end
  end, stop = function()
    local raids = false

    for index = #queue, 1, -1 do
      local id = queue[index].id
      local one = not queue[index].ok and BN.Contract(id)

      if one then
        quiet[id] = { til = GetTime() + LATER, why = "You've said no to it a moment ago.", yours = true }
        table.remove(queue, index)

        -- a No to raids is one for this evening
        if one.category == 2 then
          BN.Under(BN.me, "noOnce")["raid" .. id] = time() + TODAY
          raids = true
        end
      end
    end

    BN.Say(raids and "No raid contracts for now. I ask again tomorrow, and the settings have a tick for them." or "Not now. I ask again in 5 minutes.")
    BN.Changed()
  end })
end

-- op: "claim" or "accept". ok: it's your own click, so nothing is announced. Returns whether it's going to be done.
function BN.Queue(op, id, ok)
  local one = BN.Contract(id)

  -- one that takes gold is never touched. It isn't given back, and Ebonhold asks for each of them itself.
  if not one or (one.cost or 0) > 0 or BN.Queued(id) or Old() or quiet[id] and quiet[id].til >= GetTime() then
    return false
  end

  queue[#queue + 1] = { op = op, id = id, ok = ok or op == "accept" and (follows[id] or 0) > GetTime() }
  Announce()

  return true
end

-- gives a contract of the board up, after a click of yours
function BN.GiveUp(id)
  BN.Call(BN.Part("Callboard", "Abandon"), id)
  BN.After(0.6, function() BN.AskBoard(true) end)
end

-- your own click: what you've said no to counts again
function BN.AllowBoard()
  for id, one in pairs(quiet) do
    if one.yours then
      quiet[id] = nil
    end
  end
end

function BN.StopBoard()
  queue = {}
  BN.StopSoon("board")
end

-- why a contract isn't taken right now, for the list. yours: because you've said no.
function BN.Refused(id)
  local one = quiet[id]

  if one and one.til > GetTime() then
    return one.why, one.yours or false
  end
end

local REASONS = {
  far = "You must stand next to a call board.", dead = "Not while you are dead.", unknown = "The board doesn't know it.",
  notoffered = "The board doesn't have it right now.", inlog = "It's in your quest log already.", exhausted = "Its tally is full.",
  full = "Your quest log is full.", cannot = "Your character can't take it.", nothing = "There was nothing to turn in.",
  notcomplete = "It isn't done yet." }

-- these don't change by waiting a moment
local FINAL = { cannot = true, exhausted = true, notoffered = true, unknown = true }

function BN.Reason(reason)
  return REASONS[reason] or "The board said no."
end

local function Answer(result)
  if type(result) ~= "table" or result.op ~= "accept" and result.op ~= "claim" then
    return
  end

  local one = waiting

  waiting = nil

  if result.ok and one and one.all then
    changedAt, pauses = GetTime(), 0
    BN.Say("Turned in %s: +%s ashes.", BN.Plural(max(#one.all, result.count or 0), "board contract"), BN.Number(result.ashes or 0))
    earned.count = earned.count + max(#one.all, result.count or 0)
    earned.ashes = earned.ashes + (result.ashes or 0)
    earned.shards = earned.shards + (result.shards or 0)
    earned.caches = earned.caches + (type(result.caches) == "table" and #result.caches or 0)
  elseif result.ok then
    local x, y, _, map = BN.Here()

    changedAt, pauses = GetTime(), 0

    if x and not BN.Owns("callboard") then
      local board, far = BN.BoardNear(map, x, y)

      Seen(board and far <= NEAR + 4 and board or nil)
    end

    if result.op == "claim" then
      local quest = one and BN.Contract(one.id)

      if quest then
        BN.Say("%s: +%s ashes%s.", quest.title, BN.Number(result.ashes or quest.ashes or 0), (quest.max or 1) > 1 and format(", %d of %d", min(quest.max, (quest.done or 0) + 1), quest.max)
          or "")
      end

      earned.count = earned.count + max(1, result.count or 1)
      earned.ashes = earned.ashes + (result.ashes or 0)
      earned.shards = earned.shards + (result.shards or 0)
      earned.caches = earned.caches + (type(result.caches) == "table" and #result.caches or 0)
    end
  elseif result.reason == "far" then
    queue = {}
    NoBoard()
  elseif result.reason == "full" then
    for index = #queue, 1, -1 do
      if queue[index].op == "accept" then
        table.remove(queue, index)
      end
    end
  elseif one and one.all then
    alone = GetTime() + 60              -- then one after the other
  elseif one then
    quiet[one.id] = { til = GetTime() + (FINAL[result.reason] and 120 or 8), why = BN.Reason(result.reason) }
  end

  if BN.OnBoardAnswer then
    BN.OnBoardAnswer(one, result)
  end

  BN.Changed()
end

-- does it still make sense? A lot can happen while something waits for its turn, or for your click.
local function Fits(one)
  local quest = BN.Contract(one.id)

  return quest ~= nil and (one.op == "claim" and BN.State(quest) == DONE or one.op == "accept" and BN.State(quest) == FREE and not BN.LogFull())
end

-- Several that are done go in one request, like with the button "Claim All" of Ebonhold's own window. Only when each of them has its yes, because it takes
-- everything that's done. It leaves out what takes gold.
local function All(now)
  local ids, done = {}, BN.Finished()

  for _, item in ipairs(queue) do
    if item.op == "claim" and item.ok then
      ids[item.id] = true
    end
  end

  for _, one in ipairs(done) do
    if not ids[one.questId] then
      return nil
    end
  end

  if #done < 2 or alone > now then
    return nil
  end

  local list = {}

  for index = #queue, 1, -1 do
    if queue[index].op == "claim" then
      list[#list + 1] = table.remove(queue, index).id
    end
  end

  return { op = "claim", id = 0, ok = true, all = list, ids = ids }
end

local function Work()
  local now = GetTime()

  if waiting and now - waiting.at > LOST then
    waiting = nil
    BN.AskBoard(true)
  end

  local dropped = false

  for index = #queue, 1, -1 do
    if not Fits(queue[index]) then
      table.remove(queue, index)
      dropped = true
    end
  end

  if dropped then
    Announce()
  end

  if waiting or #queue == 0 or Old() or now - spokeAt < GAP or not CanWork() then
    return
  end

  local one = All(now)

  for index, item in ipairs(not one and queue or {}) do
    if item.ok then
      one = table.remove(queue, index)
      break
    end
  end

  if not one then
    Announce()
    return
  end

  one.at, spokeAt, waiting = now, now, one

  for _, id in ipairs(one.all or { one.id }) do
    follows[id] = one.op == "claim" and now + GRACE or nil
  end

  BN.Call(BN.Part("Callboard", one.op == "claim" and "Claim" or "Accept"), one.id)
  BN.Changed()
end

BN.Start(function()
  local service = BN.Part("Callboard")

  -- its name on a client in another language
  for _, name in ipairs({ "Hero's Call Board", "Objectives Board" }) do
    BN.BOARD_NAMES[BN.Theirs(name)] = true
  end

  if type(service) == "table" and type(service.OnChanged) == "function" and not listening then
    listening = true
    BN.Call(service.OnChanged, function(event, payload)
      if event == "result" then
        BN.Safe(Answer, payload)
      else
        askedAt = GetTime()
        BN.Changed()
      end
    end)
  end

  BN.After(6, function()
    if not BN.Board() then
      BN.AskBoard(true)
    end
  end)
  BN.Every(0.2, Work)
  -- whatever is done gets turned in, also when nothing is on
  BN.Every(1, function()
    if BN.opt.claim and not waiting and not Old() and BN.CanBoard() then
      for _, one in ipairs(BN.Finished()) do
        BN.Queue("claim", one.questId)
      end
    end
  end)
end)

-- A contract that you've given up in your quest log stays out of the route that's on. Without a route that's only your quest log.
local leaving

if SetAbandonQuest and AbandonQuest then
  hooksecurefunc("SetAbandonQuest", function() leaving = select(9, GetQuestLogTitle(GetQuestLogSelection())) end)
  hooksecurefunc("AbandonQuest", function()
    local one = BN.ready and leaving and BN.Contract(leaving)

    -- not when it was this addon, because you've left a dungeon
    if one and not BN.giving then
      if BN.Routes.Drop(leaving) then
        BN.Say("I leave \"%s\" out of this route, because you've given it up.", one.title)
      end

      BN.AskBoard()
      BN.Changed()
    end

    leaving = nil
  end)
end

-- a new level opens new contracts, in a dungeon, too
BN.On("PLAYER_LEVEL_UP", function() BN.After(2, function() BN.AskBoard(true) end) end)

-- keeps the board's numbers right while somebody looks at them
function BN.KeepBoard()
  if GetTime() - askedAt > FRESH then
    BN.AskBoard(true)
  end
end

-- The next prize of the week: { count = contracts that it needs, have }, and how the bar for the cache stands
function BN.Prizes()
  local board = BN.Board()

  if not board then
    return nil
  end

  local nextOne

  for _, step in ipairs(type(board.rail) == "table" and board.rail or {}) do
    if step.count > (board.weeklyClaims or 0) and not nextOne then
      nextOne = step
    end
  end

  return { have = board.weeklyClaims or 0, need = nextOne and nextOne.count, cache = board.cacheProgress or 0, full = max(1, board.cacheRequired
    or 1) }
end

-- seconds until the daily and the weekly tallies start again
function BN.Resets()
  local daily, weekly = BN.Call(BN.Part("Callboard", "GetResetTimers"))

  return floor(tonumber(daily) or 0), floor(tonumber(weekly) or 0)
end
