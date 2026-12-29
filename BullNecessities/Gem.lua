-- One quest inside of a dungeon is worth a stop: in the Sunken Temple the Shade of Eranikus drops a green gem. The gem begins a quest, and it's turned in right there, at the brazier behind him that's called Essence
-- Font. It brings a lot more experience than others do. So the contract for the Sunken Temple comes first as long as that quest is open for you, and in there the pointer goes through it step by step. Moovelong takes
-- nobody out before that's done, or before you've said that you don't want it.

local _, BN = ...

local Level = BN.Level
local find, format, sub = string.find, string.format, string.sub

local TEMPLE, GEM, QUEST, SHADE = 109, 10454, 3373, 5709        -- the map, the gem, its quest, and who drops it
local FROM, TOP = 48, 80                -- its levels: below 48 the game doesn't give it to anybody, and at 80 nobody needs experience
local BOSS, TITLE = "Eranikus", "The Essence of Eranikus"
local STEP = { { QUEST }, TITLE }       -- like a step of the guide's other quests, see Level.lua
local AFTER = 150                       -- seconds that the pointer waits for the loot when no gem comes
local FRESH = 8                         -- a quest that's offered so many seconds after your click on the gem is the gem's
local WHY = "Its quest brings a lot of experience."

local Gem = {}

BN.Gem = Gem

local died                              -- when he has fallen
local clicked = -999                    -- when you've used the gem
local no = false                        -- you don't want it, or it's done, until you're out of there
local had = false                       -- its quest was in your log when we've looked last

-- is that quest still open for you?
function Gem.Open()
  return UnitLevel("player") < TOP and not Level.QuestDone(STEP)
end

-- is a dungeon worth more than others because of it?
function Gem.For(dungeon)
  return dungeon ~= nil and dungeon.id == TEMPLE and UnitLevel("player") >= FROM and Gem.Open()
end

-- a bit too early for it: some levels later the same dungeon is worth more
function Gem.Early(dungeon)
  return dungeon ~= nil and dungeon.id == TEMPLE and UnitLevel("player") < FROM and Gem.Open()
end

local function Here()
  local here = BN.InDungeon()

  return here ~= nil and here.id == TEMPLE
end

-- the server's list knows whether he's alive, and when he isn't on it the fight itself does
local function Dead()
  local _, list = BN.BossList()

  for _, boss in ipairs(list or {}) do
    if find(boss.name or "", BOSS, 1, true) then
      died = boss.dead and (died or GetTime()) or nil
    end
  end

  return died ~= nil
end

-- the macro for your click: the gem in your bags
local function Macro()
  for bag = 0, UnitAffectingCombat("player") and -1 or 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      if find(GetContainerItemLink(bag, slot) or "", "item:" .. GEM .. ":", 1, true) then
        return format("/use %d %d", bag, slot)
      end
    end
  end
end

function Gem.No()
  no = true
  BN.StopSoon("gem")
  Level.Look()
  BN.Changed()
end

-- what the pointer says about it, or nil when there's nothing to do
function Gem.View()
  if not Here() then
    died, no, had = nil, false, false
    BN.StopSoon("gem")

    return nil
  end

  local dead, quest = Dead(), Level.InLog(STEP) ~= nil

  -- turned in, or thrown away: either way that's it for this visit
  no, had = no or had and not quest, quest

  if no or not Gem.Open() then
    BN.StopSoon("gem")

    return nil
  end

  local view
  local have = (GetItemCount(GEM) or 0) > 0

  if quest then
    view = { title = "Put the gem into the brazier", line = "behind the Shade of Eranikus", note = "It's called Essence Font." }
  elseif have then
    view = { title = "Use the green gem in your bags", line = "the Essence of Eranikus begins a quest", less = "it begins a quest" }
  elseif dead and GetTime() - died < AFTER then
    view = { title = "Loot the green gem", line = "from the Shade of Eranikus" }
  end

  if have and not quest then
    if not BN.HasSoon("gem") then
      BN.Soon({ key = "gem", keep = true, click = true, text = "Use the Essence of Eranikus", why = WHY, macro = Macro, clicked = function() clicked = GetTime() end, run = function() end, stop = Gem.No })
    end
  else
    BN.StopSoon("gem")
  end

  if view then
    view.step, view.note = "contracts", view.note or WHY
    view.button = { "Skip it", Gem.No, "Goes on without this quest." }
  end

  return view
end

-- Is this the gem's quest? In other languages it has another name, but then it's in your log, or it comes right after your click.
function Gem.Is(title)
  if not Here() or no or not Gem.Open() then
    return nil
  end

  local quest = Level.InLog(STEP)

  return (title == TITLE or quest and quest.title == title or GetTime() - clicked < FRESH) and STEP or nil
end

-- too early after all: it goes on without it, and the gem stays with you
BN.On("UI_ERROR_MESSAGE", function(text)
  if text and text == ERR_QUEST_FAILED_LOW_LEVEL and GetTime() - clicked < FRESH and Here() then
    BN.Say("The quest of the green gem needs a higher level. Keep the gem: the brazier in the Sunken Temple takes it later, too.")
    Gem.No()
  end
end)

BN.On("COMBAT_LOG_EVENT_UNFILTERED", function(_, event, _, _, _, guid)
  if (event == "UNIT_DIED" or event == "PARTY_KILL") and type(guid) == "string" and tonumber(sub(guid, 9, 12), 16) == SHADE then
    died = GetTime()
  end
end)
