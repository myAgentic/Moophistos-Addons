-- Does the work: one step after the other and one member at a time, and always waits for the server's answer. What is left to do is
-- saved, so it can go on after a stop, a /reload or a new login.
--
-- The game can only add a rank at the end of the list, remove the last one, and move a member by one rank. So a new rank in the middle
-- is made like this: add one at the end, give it the name and the rights of the rank above, bring the members of that one down into it,
-- and go on with the next rank above, until the free place is where the new rank belongs. Everybody always goes into a rank that has
-- their own rank's name and rights, so nobody has other rights than before, not even in between.

local ADDON, MR = ...
local CreateFrame = MooSize.Frame

local max, min = math.max, math.min
local format = string.format

local GAP, SLOW = 0.5, 2                -- seconds between two moves, and once the server doesn't answer in time
local ANSWER = 5                        -- seconds to wait for an answer
local ASK = 10.5                        -- the game asks the server for its members at most every 10 seconds and swallows the rest
local NEWEST = 12                       -- seconds that such a list counts as new
local GONE = MR.EmptyRank("Removed")   -- what the last rank is called right before it goes

local driver = CreateFrame("Frame")
local job                               -- what's being done, or what was stopped
local thread                            -- does it
local waiting                           -- for the line about the member who was just moved
local sent, asked = -100, -100          -- when the last move went out, and when the members were last asked for
local came, trusted                     -- the list arrived; when it did, if it was an answer to our own question
local unsure = true                     -- something happened that the list doesn't have yet
local gap, silence, mute, quiet = GAP, 0, 0, false  -- see Shift
local pace = GAP + 0.1                  -- seconds that a member takes, measured
local belongs = {}                      -- where everybody has to be in the end
local touched, late = {}, {}            -- who was moved by somebody else meanwhile, and whose line hasn't come yet
local note = ""                         -- what it's doing right now
local last                              -- the last move of members that's done: { list, text }. It can be put back until the window closes.

-- Which rank stands where, once the first `count` steps are done. Every place has the number that its rank had in the beginning, or
-- "new", or "gone".
local function Places(work, count)
  local places = {}

  for index, which in ipairs(work.start) do
    places[index] = which
  end

  for index = 1, count do
    local step = work.steps[index]

    if step[1] == "add" then
      places[#places + 1] = "new"
    elseif step[1] == "write" then
      places[step[2]] = step[3]
    elseif step[1] == "delete" then
      places[#places] = nil
    end
  end

  return places
end

local function Rank(work, which)
  return which == "new" and work.new or which == "gone" and GONE or work.ranks[which]
end

-- The plans

local function Step(work, ...)
  work.steps[#work.steps + 1] = { ... }
end

-- brings a free place to where it's needed: the ranks in between make room, one after the other
local function Slide(work, free, goal)
  while free ~= goal do
    local down = free > goal
    local from = down and free - 1 or free + 1

    Step(work, "write", free, Places(work, #work.steps)[from])
    Step(work, "empty", from, down)
    free = from
  end
end

local function Plan(kind)
  local work = { kind = kind, steps = {}, start = {}, size = MR.RankCount() }

  for index = 1, work.size do
    work.start[index] = index
  end

  return work
end

-- A new rank below the one with that number, with the rights of the rank `like`. It takes the place of the rank `empty`, if there is
-- one that nobody is in, or else a new one is added.
function MR.PlanNew(below, name, like, empty)
  local work = Plan("new")
  local free, goal = empty, below + 1

  work.new, work.like, work.empty = { name = name }, like, empty

  if not empty then
    Step(work, "add")
    free = work.size + 1
  elseif empty <= below then
    goal = below
  end

  Slide(work, free, goal)
  Step(work, "write", goal, "new")
  work.place = goal

  return work
end

-- takes a rank away; its members go to the one above, or to the one below
function MR.PlanRemove(rank, up)
  local work = Plan("remove")

  work.rank, work.up, work.name = rank, up, MR.RankName(rank)
  work.other = MR.RankName(up and rank - 1 or rank + 1)

  if up then
    Step(work, "empty", rank, false)
  end

  Slide(work, rank, work.size)
  Step(work, "write", work.size, "gone")
  Step(work, "delete")

  return work
end

-- everything back to where it was before a new rank that isn't finished: the same steps the other way round
local function PlanBack(old)
  local from = old.at
  local current = old.steps[from]
  local work = { kind = "back", steps = {}, size = old.size, ranks = old.ranks, new = old.new }

  work.start = Places(old, current[1] == "add" and from or from - 1)

  -- it could have been stopped before or after the rank was saved, so save it again
  if current[1] == "write" then
    Step(work, "write", current[2], current[3])
  end

  for index = from, 1, -1 do
    local step = old.steps[index]

    if step[1] == "empty" then
      Step(work, "empty", step[3] and step[2] + 1 or step[2] - 1, not step[3])
    elseif step[1] == "write" then
      local before = Places(old, index - 1)[step[2]]

      Step(work, "write", step[2], before == "new" and "gone" or before)
    elseif step[1] == "add" then
      Step(work, "delete")
    end
  end

  return work
end

-- how many members have to be moved, from that step on
function MR.Moves(work, from)
  local count = 0

  for index = from or 1, #work.steps do
    local step = work.steps[index]

    if step[1] == "empty" then
      count = count + MR.CountIn(step[2])
    end
  end

  return count
end

function MR.Seconds(work, moves, from)
  return moves * pace + (#work.steps - (from or 1) + 1) * 1.2
end

-- What follows runs in the thread: it can wait.

-- until the test returns something, or the time is up
local function Until(test, seconds)
  local stop = GetTime() + seconds

  while true do
    local got = test()

    if got or GetTime() >= stop then
      return got
    end

    coroutine.yield()
  end
end

local function Pause(seconds)
  Until(function() end, seconds)
end

-- Ends the thread. The job stays, so that it can go on later.
local function Halt(reason, ...)
  coroutine.yield(select("#", ...) > 0 and format(reason, ...) or reason)
end

-- The members as the server has them now. That can take a few seconds.
local function Fresh()
  local before = note

  MR.ShowOffline()

  for try = 1, 5 do
    note = "Asking the server for the members..."
    Until(function() return GetTime() - asked >= ASK end, ASK)
    came, asked = nil, GetTime()
    GuildRoster()

    -- "soon" is only a sign that something changed, but better than nothing
    if Until(function() return came == "now" or try > 3 and came end, 4) then
      MR.ReadMembers()
      trusted, unsure, note = GetTime(), false, before
      return
    end
  end

  Halt("The server doesn't send the list of members. Try it again in a minute.")
end

-- for something that the server has to do; asks for a new list before it gives up
local function Expect(test, reason, ...)
  if not Until(test, ANSWER) then
    Fresh()

    if not Until(test, 2) then
      Halt(reason, ...)
    end
  end
end

local function Guard()
  if not Until(MR.GuildKey, 10) or MR.GuildKey() ~= job.guild then
    Halt("You're not in the guild any more that this was for.")
  elseif job.kind == "kick" and not CanGuildRemove() then
    Halt("Your rank may not remove anybody any more.")
  elseif job.kind ~= "move" and job.kind ~= "kick" and not IsGuildLeader() then
    Halt("Only the guild leader can change the ranks, and that's not you any more.")
  end

  -- the game's own window for ranks would save an old state over ours
  if GuildControlPopupFrame and GuildControlPopupFrame:IsShown() then
    GuildControlPopupFrame:Hide()
    MR.Say("Guild Control stays closed until this is done.")
  end
end

-- Moves one member by one rank. Returns what went wrong, if something did, or else the name of their new rank.
local function Shift(name, down)
  local member = MR.Member(name)
  local before = member.rank

  Until(function() return GetTime() - sent >= gap end, gap)

  if GetTime() - sent < 10 then
    pace = pace * 0.9 + (GetTime() - sent) * 0.1
  end

  sent = GetTime()
  waiting = not quiet and { name = name, what = down and "demoted" or "promoted" } or nil

  if down then
    GuildDemote(name)
  else
    GuildPromote(name)
  end

  -- this server does it, but doesn't say so
  if quiet then
    member.rank = before + (down and 1 or -1)
    unsure = true

    return
  end

  local answer = Until(function() return waiting.answer end, ANSWER)

  waiting = nil

  if answer then
    silence = 0

    return answer.problem, answer.rank
  end

  -- No answer. The list of the members says if it worked.
  gap, late[name] = min(gap * 2, SLOW), true
  Fresh()
  member = MR.Member(name)

  if not member then
    return "gone"
  elseif member.rank ~= before then
    mute = mute + 1

    if mute > 1 then
      quiet, gap = true, GAP
    end

    return
  end

  silence = silence + 1

  if silence > 2 then
    Halt("The server doesn't react. %s and everybody after that are still where they were.", name)
  end

  return "again"
end

-- brings everybody who is in that rank one place down or up; called: what their rank has to be called then
local function Empty(from, down, called)
  local to = down and from + 1 or from - 1
  local tries = {}

  while true do
    local name = MR.FirstIn(from)

    if name then
      Guard()
      tries[name] = (tries[name] or 0) + 1

      if tries[name] > 4 then
        Halt("%s can't be moved out of rank %d, %s.", name, from, MR.RankName(from))
      end

      local problem, landed = Shift(name, down)

      if problem == "rights" then
        Halt("The server says that you aren't allowed to do that.")
      elseif problem == "busy" then
        Pause(3)
      elseif problem and problem ~= "again" then
        Fresh()
      elseif landed and landed ~= called and MR.Member(name).rank == to then
        -- The server still has the old name there, so maybe the old rights, too. Back with them, and save that rank again.
        Shift(name, not down)
        job.at = max(1, job.at - 1)
        Halt("The server hasn't saved rank %d. %s is back where they were. Press Continue to try it again.", to, name)
      elseif not problem then
        job.moved = job.moved + 1
      end

      MR.Changed()
    elseif unsure then
      Fresh()
    else
      return
    end
  end
end

-- The guild bank: how many tabs there are, and every page of them once.

local function KnowBank()
  if not MR.BankKnown() then
    MR.AskBank(-1)

    if not Until(MR.BankKnown, ANSWER) and (GetNumGuildBankTabs() or 0) > 5 then
      Halt("The server doesn't say how many tabs your guild bank has. Open the guild bank once, then try again.")
    end
  end
end

local function EachPage(run)
  for number = 0, MR.BankPages() - 1 do
    local try = 0

    while MR.BankPage() ~= number do
      try = try + 1

      if try > 3 then
        Halt("The server doesn't show page %d of the guild bank.", number + 1)
      end

      MR.AskBank(number)
      Until(function() return MR.BankPage() == number end, ANSWER)
    end

    run()
  end
end

local function ReadRanks()
  local ranks = {}

  EachPage(function()
    for index = 1, MR.RankCount() do
      ranks[index] = MR.ReadRank(index, ranks[index])
    end
  end)

  return ranks
end

local function Write(index, rank)
  EachPage(function()
    MR.WriteRank(index, rank)
    Pause(0.8)
  end)
end

-- The steps

local DO = {}

function DO.add()
  local wanted = #Places(job, job.at)

  note = "Adding a rank at the end..."

  if MR.RankCount() < wanted then
    GuildControlAddRank(job.new.name)
    Expect(function() return MR.RankCount() >= wanted end, "The server didn't add a rank.")
  end
end

function DO.write(step)
  local rank = Rank(job, step[3])

  note = format("Saving rank %d, %s...", step[2], rank.name)
  Write(step[2], rank)

  -- if it still shows the old name after this, then the line about the first member who goes there tells what the server has
  Until(function() return MR.RankName(step[2]) == rank.name end, ANSWER)
end

function DO.empty(step)
  local from, down = step[2], step[3]
  local to = down and from + 1 or from - 1
  local called = Rank(job, Places(job, job.at)[to]).name

  note = format("%s from place %d to %d", called, from, to)
  Empty(from, down, called)
end

function DO.delete()
  local last = #Places(job, job.at - 1)

  if MR.RankCount() >= last then
    -- who joins the guild starts in the last rank, so have a look
    Fresh()

    if MR.FirstIn(last) then
      Empty(last, false, MR.RankName(last - 1))
    end

    note = "Removing the empty rank at the end..."
    GuildControlDelRank(MR.RankName(last))
    Expect(function() return MR.RankCount() < last end, "The server didn't remove the last rank, called %s. Nobody is in it, so you "
      .. "can also remove it yourself, in Guild Control.", GONE.name)
  end
end

-- Where the members belong

local function Goals()
  local places, goals = Places(job, #job.steps), {}

  for index, which in ipairs(places) do
    goals[which] = index
  end

  if job.kind == "remove" then
    goals[job.rank] = goals[job.up and job.rank - 1 or job.rank + 1]
  end

  return goals, #places
end

-- Everybody belongs where the rank goes that they have now. done: how many steps are done.
local function Baseline(done)
  local goals, last = Goals()
  local step = job.steps[done + 1]

  -- Is a rank being saved right now? Who is in there already came with it, when this step was done the first time.
  local places = Places(job, step and step[1] == "write" and done + 1 or done)

  belongs, touched = {}, {}

  for _, member in ipairs(MR.Members()) do
    local which = places[member.rank]

    -- somebody who joined the guild when the added rank was still unfinished
    if which == "new" and member.rank ~= goals.new then
      which = nil
    end

    belongs[member.name] = goals[which or ""] or last
  end

  job.total = job.moved + MR.Moves(job, job.at)
end

-- After a crash the saved step can be an old one. The ranks themselves tell how far it got. Returns how many steps are done.
local function Locate()
  local now, found = {}, nil

  for index = 1, MR.RankCount() do
    now[index] = MR.ReadRank(index)
  end

  -- first with the rights, then only by the names, in case somebody has changed some rights since
  for _, strict in ipairs({ true, false }) do
    for done = 0, #job.steps do
      local places = Places(job, done)
      local fits = #places == #now

      for index, which in ipairs(places) do
        local rank = Rank(job, which)
        local named = now[index] and (now[index].name == rank.name or which == "new" and now[index].name == "")

        fits = fits and named and (not strict or index == 1 or which == "new" or MR.SameRights(now[index], rank))
      end

      if fits and (not found or done == job.at - 1) then
        found = done
      end
    end

    if found then
      break
    end
  end

  if not found then
    Halt("The ranks aren't the way MooRanks left them, so it can't go on safely. Have a look at them in Guild Control.")
  end

  -- Of the rank that was saved last, maybe only the rights for the first tabs of the bank came through. So save that one again.
  job.at = job.steps[found] and job.steps[found][1] == "write" and found or found + 1

  return found
end

local function List(names)
  local text = table.concat(names, ", ", 1, min(#names, 5))

  return #names > 5 and format("%s and %d more", text, #names - 5) or text
end

-- the last look: is everything the way it should be?
local function Finish()
  local places = Places(job, #job.steps)
  local wrong, strays, moved = {}, {}, {}

  for round = 1, 2 do
    note = "Checking the result..."
    Fresh()

    local now = ReadRanks()

    wrong = {}

    for index = 2, #places do
      local rank = Rank(job, places[index])

      if not now[index] or now[index].name ~= rank.name or not MR.SameRights(rank, now[index]) then
        wrong[#wrong + 1] = rank.name

        if round == 1 and now[index] then
          Write(index, rank)
        end
      end
    end

    if #wrong == 0 then
      break
    end
  end

  for name, goal in pairs(belongs) do
    local member = MR.Member(name)

    if member and member.rank ~= goal then
      if touched[name] then
        moved[#moved + 1] = name
      else
        for _ = 1, MR.MOST do
          if member and member.rank ~= goal and name ~= UnitName("player") then
            Guard()
            Shift(name, goal > member.rank)
            member = MR.Member(name)
          end
        end

        if member and member.rank ~= goal then
          strays[#strays + 1] = name
        end
      end
    end
  end

  if MR.BankPages() > 1 then
    MR.AskBank(0)
  end

  if job.kind == "new" then
    MR.Say("done. %s is rank %d now, right below %s. %s moved, and everybody kept the name and the rights of their rank.", job.new.name,
      job.place, MR.RankName(job.place - 1), MR.Plural(job.moved, "member"))
    MR.Say("%s, and Guild Control changes them. To put members into the new rank, use the Members page.", job.like == job.empty
      and "it kept its own rights" or format("it has the same rights as %s for now", job.ranks[job.like].name))
  elseif job.kind == "remove" then
    MR.Say("done. The rank %s is gone, and who was in it is in %s now. Everybody else kept the name and the rights of their rank.",
      job.name, job.other)
  else
    MR.Say("done. The ranks are the way they were before.")
  end

  if #wrong > 0 then
    MR.Say("|cffff9040please look at the rights of %s in Guild Control, the server didn't take all of them.|r", List(wrong))
  end

  if #strays > 0 then
    MR.Say("|cffff9040these aren't in the rank where they should be: %s.|r", List(strays))
  end

  if #moved > 0 then
    MR.Say("promoted or demoted by somebody else meanwhile: %s. Have a look if their rank is right.", List(moved))
  end
end

-- Many members at once. Each entry of the list: { name, the rank that they go to, the one that they had when it was decided }

-- Somebody else has brought them to a rank that isn't on the way: that counts, and not what was decided before it.
local function Elsewhere(entry, member)
  return entry[3] ~= nil and (member.rank < min(entry[2], entry[3]) or member.rank > max(entry[2], entry[3]))
end

-- brings them to their new rank, one after the other. others: those who were moved by somebody else meanwhile
local function MoveOne(entry, refused, others)
  local name, goal = entry[1], entry[2]

  for _ = 1, MR.MOST * 2 do
    local member = MR.Member(name)

    if not member or member.rank == goal or refused[name] then
      return
    elseif touched[name] or Elsewhere(entry, member) then
      others[name] = true
      return
    end

    Guard()
    note = format("%s to %s", name, MR.RankName(goal))

    local problem = Shift(name, goal > member.rank)

    if problem == "rights" then
      Halt("The server says that you aren't allowed to do that.")
    elseif problem == "busy" then
      Pause(3)
    elseif problem == "high" or problem == "low" then
      refused[name] = true
    elseif problem == "gone" then
      Fresh()
    elseif not problem then
      job.moved = job.moved + 1
    end

    MR.Changed()
  end
end

local function MoveAll()
  local failed, gone, left, refused, others = {}, {}, {}, {}, {}

  for round = 1, 2 do
    -- the second time only those who aren't where they should be
    while job.list[job.at] do
      MoveOne(job.list[job.at], refused, others)
      job.at = job.at + 1
    end

    note = "Checking the result..."
    Fresh()
    failed, gone, left = {}, {}, {}

    for _, entry in ipairs(job.list) do
      local member = MR.Member(entry[1])

      if not member then
        gone[#gone + 1] = entry[1]
      elseif member.rank ~= entry[2] and (others[entry[1]] or Elsewhere(entry, member)) then
        left[#left + 1] = entry[1]
      elseif member.rank ~= entry[2] then
        failed[#failed + 1] = entry[1]
      end
    end

    if #failed == 0 or round == 2 then
      break
    end

    job.at = 1
  end

  MR.Say("done. %s: %s.", job.text, MR.Plural(#job.list - #failed - #gone - #left, "member"))
  last = not job.undo and { list = job.list, text = job.text, count = #job.list - #failed - #gone - #left } or nil

  if #failed > 0 then
    MR.Say("|cffff9040not in the rank where they should be: %s.|r", List(failed))
  end

  if #left > 0 then
    MR.Say("promoted or demoted by somebody else meanwhile, so I left them alone: %s.", List(left))
  end

  if #gone > 0 then
    MR.Say("not in the guild any more: %s.", List(gone))
  end
end

-- Members who leave the guild for good, because somebody has ticked them and said yes. Each entry of the list: { name, days away }
local function Kick(name)
  Until(function() return GetTime() - sent >= gap end, gap)
  sent, waiting = GetTime(), { name = name, what = "left" }
  GuildUninvite(name)

  local answer = Until(function() return waiting.answer end, ANSWER)

  waiting = nil

  if answer then
    silence = 0

    return answer.problem
  end

  gap = min(gap * 2, SLOW)
  Fresh()

  if not MR.Member(name) then
    return
  end

  silence = silence + 1

  if silence > 2 then
    Halt("The server doesn't react. %s and everybody after that are still in the guild.", name)
  end

  return "again"
end

local function KickAll()
  local out, back, still = {}, {}, {}

  while job.list[job.at] do
    local name = job.list[job.at][1]

    for try = 1, 4 do
      local member = MR.Member(name)

      if not member then
        break
      elseif member.online then
        -- he has come back since it was decided
        back[#back + 1] = name
        break
      end

      Guard()
      note = name

      local problem = Kick(name)

      if problem == "rights" then
        Halt("The server says that you aren't allowed to do that.")
      elseif problem == "busy" then
        Pause(3)
      elseif problem == "high" or problem and try == 4 then
        still[#still + 1] = name
        break
      elseif not problem or problem == "gone" then
        job.moved, out[#out + 1] = job.moved + 1, name
        break
      end
    end

    job.at = job.at + 1
    MR.Changed()
  end

  MR.Say("done. Not in the guild any more: %s.", MR.Plural(job.moved, "member"))

  if #back > 0 then
    MR.Say("online right now, so still in the guild: %s.", List(back))
  end

  if #still > 0 then
    MR.Say("|cffff9040still in the guild, the server didn't let them go: %s.|r", List(still))
  end
end

local function Work()
  Guard()

  if unsure or not trusted or GetTime() - trusted > NEWEST then
    Fresh()
  end

  if job.kind == "move" then
    MoveAll()
    return
  elseif job.kind == "kick" then
    KickAll()
    return
  end

  KnowBank()

  local done = job.at - 1

  if not job.ranks then
    note = "Reading the ranks and their rights..."
    job.ranks = ReadRanks()

    if job.like then
      local like = job.ranks[job.like]

      job.new = { name = job.new.name, gold = like.gold, flags = like.flags, tabs = like.tabs }
    end

    if job.empty and MR.FirstIn(job.empty) then
      Halt("Somebody is in %s now, so its place isn't free.", MR.RankName(job.empty))
    end
  elseif job.old then
    done = Locate()
  end

  job.old = nil
  Baseline(done)

  if job.tell then
    SendChatMessage(job.tell, "GUILD")
    job.tell = nil
  end

  while job.steps[job.at] do
    job.began = true
    Guard()
    DO[job.steps[job.at][1]](job.steps[job.at])
    job.at = job.at + 1
    MR.Changed()
  end

  Finish()
end

-- The outside

local function Save()
  MR.db.jobs[GetRealmName() .. "/" .. UnitName("player")] = job
end

local function Drop()
  job, thread, waiting = nil, nil, nil
  Save()
  MR.HideOffline()
  MR.Changed()
end

-- before the first step there is nothing that could go on
local function Rest(reason)
  thread, waiting, unsure = nil, nil, true

  if job.began or (job.kind == "move" or job.kind == "kick") and job.moved > 0 then
    job.paused = reason
    MR.Say("stopped. %s", reason)
    MR.HideOffline()
    MR.Changed()
  else
    MR.Say("%s Nothing was changed.", reason)
    Drop()
  end
end

driver:SetScript("OnUpdate", function()
  local current = thread

  if not current then
    return
  end

  local ok, reason = coroutine.resume(current)

  -- an event can have stopped it in the middle of that
  if thread ~= current then
    return
  elseif not ok then
    Rest("Something went wrong in MooRanks itself.")
    geterrorhandler()(reason)
  elseif coroutine.status(current) == "dead" then
    Drop()
  elseif reason then
    Rest(reason)
  end
end)

local function Launch()
  job.paused = nil
  gap, silence, mute, quiet = GAP, 0, 0, false
  touched, late = {}, {}
  thread = coroutine.create(Work)
  MR.Changed()
end

-- tell: a line for the guild, or nothing
function MR.Start(work, tell)
  if job then
    return
  end

  job, last = work, nil
  job.guild, job.at, job.moved, job.tell = MR.GuildKey(), 1, 0, tell and tell:gsub("[|\n]", "") or nil
  job.total = job.list and job.total or MR.Moves(job)
  Save()
  Launch()
end

-- list: { name, number of the rank }, ...; text: what it was, for the last line in chat
-- undo: this one puts something back, so it isn't put back itself
function MR.StartMoves(list, text, undo)
  local total = 0

  for _, entry in ipairs(list) do
    entry[3] = MR.Member(entry[1]).rank
    total = total + math.abs(entry[2] - entry[3])
  end

  MR.Start({ kind = "move", list = list, total = total, text = text, undo = undo })
end

-- list: { name }, ...: they're out of the guild after that. The question comes before it, see Window.lua.
function MR.StartKicks(list)
  MR.Start({ kind = "kick", list = list, total = #list })
end

function MR.Stop()
  if thread then
    Rest("You stopped it.")
  end
end

function MR.Continue()
  if job and not thread then
    unsure = true
    Launch()
  end
end

-- Who has been moved by this list, and where they come from. Whoever is somewhere else by now stays there.
local function Back(list)
  local back = {}

  for _, entry in ipairs(list) do
    local member = MR.Member(entry[1])

    if member and entry[3] and member.rank ~= entry[3] and not Elsewhere(entry, member) then
      back[#back + 1] = { entry[1], entry[3] }
    end
  end

  return back
end

-- the move that's done, as long as it can be put back: { text, count }, or nil
function MR.Last()
  return not job and last or nil
end

function MR.ForgetLast()
  last = nil
  MR.Changed()
end

function MR.CanGoBack()
  if job and not thread and job.kind == "move" then
    return #Back(job.list) > 0
  elseif not job then
    return last ~= nil and #Back(last.list) > 0
  end

  return not thread and job.kind == "new" and job.steps[job.at] and true or false
end

-- how many go back
function MR.BackCount()
  local list = job and job.kind == "move" and job.list or not job and last and last.list or nil

  return list and #Back(list) or 0
end

function MR.GoBack()
  if not MR.CanGoBack() then
    return
  elseif not job or job.kind == "move" then
    local back = Back(job and job.list or last.list)

    job = nil

    return MR.StartMoves(back, "Put back where they were", true)
  end

  -- it stopped before the server had added a rank
  if job.steps[job.at][1] == "add" and MR.RankCount() <= job.size then
    MR.Say("nothing had been changed yet.")
    Drop()
    return
  end

  local work = PlanBack(job)

  work.guild, work.at, work.moved, work.total, work.began, work.old = job.guild, 1, 0, MR.Moves(work), true, job.old
  job = work
  Save()
  MR.Continue()
end

-- leaves everything the way it is now
function MR.Forget()
  if job and not thread then
    Drop()
  end
end

function MR.Job()
  return job, thread and true or false, note
end

function MR.SecondsLeft()
  if job.kind == "move" or job.kind == "kick" then
    return max(0, job.total - job.moved) * pace
  end

  return MR.Seconds(job, max(0, job.total - job.moved), job.at)
end

-- asks the server for the members, if the game does it already
function MR.Ask()
  if GetTime() - asked >= ASK then
    came, asked = nil, GetTime()
    GuildRoster()
  end
end

-- the window has just opened: show what the game has, and get the newest
function MR.Opened()
  if not thread then
    MR.ReadMembers()
    unsure = true
    MR.Ask()
  end
end

-- every second while the window is open
function MR.KeepNew()
  if not thread and unsure then
    MR.Ask()
  end
end

-- a line in chat: keeps the list of the members up to date, and tells the thread
local function Heard(event, line)
  local what, name, by, rank = MR.ReadLine(line)

  if not what then
    return
  end

  local ours = waiting and (not name or name == waiting.name)

  if what == "promoted" or what == "demoted" then
    local member = MR.Member(name)

    if event ~= "CHAT_MSG_SYSTEM" then
      return
    elseif member then
      member.rank = member.rank + (what == "demoted" and 1 or -1)
    else
      unsure = true
    end

    if ours and by == UnitName("player") and what == waiting.what then
      waiting.answer = { rank = rank }
    elseif late[name] and by == UnitName("player") then
      late[name] = nil
    else
      touched[name] = true
    end
  elseif what == "joined" then
    MR.Joined(name)
  elseif what == "left" then
    MR.Left(name)

    if ours then
      waiting.answer = { problem = waiting.what ~= "left" and "gone" or nil }
    end
  elseif ours then
    waiting.answer = { problem = what }
  end

  MR.Changed()
end

driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("GUILD_ROSTER_UPDATE")
driver:RegisterEvent("CHAT_MSG_SYSTEM")
driver:RegisterEvent("UI_ERROR_MESSAGE")
driver:RegisterEvent("ADDON_ACTION_BLOCKED")
driver:RegisterEvent("ADDON_ACTION_FORBIDDEN")
driver:SetScript("OnEvent", function(_, event, first, second)
  if event == "CHAT_MSG_SYSTEM" or event == "UI_ERROR_MESSAGE" then
    if type(first) == "string" then
      Heard(event, first)
    end
  elseif event == "GUILD_ROSTER_UPDATE" then
    -- With an argument it only means that something changed and the game may ask for the new list. Without one the list is here.
    came = first and came ~= "now" and "soon" or "now"

    if not thread then
      if first then
        unsure = true
      elseif MR.Shown() then
        MR.ReadMembers()
        trusted = GetTime() - asked < 4 and GetTime() or nil
        unsure = not trusted
      else
        trusted = nil
      end

      MR.Changed(first)
    end
  elseif event == "PLAYER_LOGIN" then
    MooRanksDB = MooRanksDB or {}
    MR.db = MooRanksDB
    MR.Dress()
    MR.db.herd = type(MR.db.herd) == "table" and MR.db.herd or {}
    MooHerd:Join("M", "MooRanks", MR.VERSION, MR.db.herd, GetAddOnMetadata(ADDON, "X-Public"))
    MR.db.ring = type(MR.db.ring) == "table" and MR.db.ring or {}
    MooRing:Join(MR.db.ring)
    MR.db.jobs = MR.db.jobs or {}
    MR.WatchBank()
    job = MR.db.jobs[GetRealmName() .. "/" .. UnitName("player")]

    if job and not job.began and job.kind ~= "move" and job.kind ~= "kick" then
      -- it was still getting ready, so there's nothing to go on with
      Drop()
    elseif job then
      job.old = true
      job.paused = job.paused or "You logged out or reloaded in the middle of it."
      MR.Remind()
    end
  elseif first == "MooRanks" and thread then
    Rest(format("The game doesn't let addons do this (%s).", tostring(second)))
  end
end)

-- somebody else asked for the members, for example the game's own window
hooksecurefunc("GuildRoster", function()
  if GetTime() - asked >= 10 then
    asked = GetTime()
  end
end)

-- Hundreds of these lines would only be in the way in your own chat. The window shows how far it is.
ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, line)
  if not thread or type(line) ~= "string" then
    return false
  end

  local what, _, by = MR.ReadLine(line)

  return (what == "promoted" or what == "demoted") and by == UnitName("player")
end)
