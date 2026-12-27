-- The quest log: which quests you have, and what is still to be done for them.

local _, BN = ...

local max = math.max
local find, gsub, match = string.find, string.gsub, string.match

BN.MAX_QUESTS = 25                      -- as many fit into the log

local byId = {}                         -- number of a quest -> { id, title, index, done, parts }
local count = 0
local soon = false
local watchers, finishers = {}, {}
local slain = nil                       -- the game's own words for "%s slain: %d/%d"

-- run(quest, part, before): something was counted
function BN.OnProgress(run)
  watchers[#watchers + 1] = run
end

-- run(quest): a quest is complete, or a complete one is turned in
function BN.OnQuestDone(run)
  finishers[#finishers + 1] = run
end

function BN.Quest(id)
  return byId[id]
end

-- all of them: number -> quest
function BN.Quests()
  return byId
end

function BN.QuestCount()
  return count
end

function BN.LogFull()
  return count >= BN.MAX_QUESTS
end

-- "Snowblind Follower slain: 3/10" is { name = "Snowblind Follower", have = 3, need = 10, kill = true }
local function ReadPart(text, kind, done)
  local words, have, need = match(text or "", "^(.-)%s*:%s*(%d+)%s*/%s*(%d+)")
  local part = { text = text or "", kind = kind, done = done and true or false, name = words or text or "", have = tonumber(have),
    need = tonumber(need) }

  if kind == "monster" then
    slain = slain or QUEST_MONSTERS_KILLED and gsub(BN.Pattern(QUEST_MONSTERS_KILLED), "%s*:%s*%(%%d%+%)/%(%%d%+%)%$$", "$")

    local name = slain and match(part.name, slain) or match(part.name, "^(.+) slain$") or match(part.name, "^(.+) killed$")

    part.name, part.kill = name or part.name, name ~= nil
  end

  return part
end

local function Read()
  local fresh, number = {}, 0

  soon = false

  for index = 1, GetNumQuestLogEntries() do
    local title, level, _, _, header, _, complete, daily, id = GetQuestLogTitle(index)

    if title and not header then
      number = number + 1

      local quest = { id = id, title = title, level = level, index = index, done = complete == 1, failed = complete == -1, daily = daily, parts = {} }

      for line = 1, GetNumQuestLeaderBoards(index) do
        quest.parts[line] = ReadPart(GetQuestLogLeaderBoard(line, index))
      end

      -- a quest without parts is done as soon as you have it, or it wants you to talk to somebody
      if id then
        fresh[id] = quest
      end
    end
  end

  local old = byId

  -- the second number counts the ones below closed headers, too
  byId, count, BN.logged = fresh, max(number, tonumber((select(2, GetNumQuestLogEntries()))) or 0), (BN.logged or 0) + 1

  for id, quest in pairs(old) do
    local now = fresh[id]

    if now and now.done and not quest.done or not now and quest.done then
      for _, run in ipairs(finishers) do
        BN.Safe(run, now or quest)
      end
    end
  end

  for id, quest in pairs(fresh) do
    local before = old[id]

    if before then
      for line, part in ipairs(quest.parts) do
        local was = before.parts[line]

        if was and (part.have or 0) > (was.have or 0) or was and part.done and not was.done then
          for _, run in ipairs(watchers) do
            BN.Safe(run, quest, part, was.have or 0)
          end
        end
      end
    end
  end

  BN.Changed()
end

local function Soon()
  if not soon then
    soon = true
    BN.After(0.3, Read)
  end
end

BN.On("QUEST_LOG_UPDATE", function()
  if BN.ready then
    Soon()
  end
end)
BN.Start(Read)

-- A quest that must be in the log but isn't sits below a closed header. Opens them all, now and then.
local opened = 0

function BN.OpenLog()
  if GetTime() - opened < 20 then
    return
  end

  opened = GetTime()

  for index = 1, GetNumQuestLogEntries() do
    local _, _, _, _, header, closed = GetQuestLogTitle(index)

    if header and closed then
      ExpandQuestHeader(0)
      Soon()
      return
    end
  end
end

-- does a text have a name in it, whatever the little words around it are?
function BN.Mentions(text, name)
  local plain = BN.Plain(name)

  return plain ~= "" and find(BN.Plain(text), plain, 1, true) ~= nil
end
