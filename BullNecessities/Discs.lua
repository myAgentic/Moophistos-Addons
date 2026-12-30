-- The Platinum Discs at the end of Uldaman. In the chamber behind Archaedas one touches them, listens to their keeper, and touches them again: that's a quest from beginning to end, and it brings a lot of
-- experience. After that they have one more for each side. Only the one for Ironforge is taken, on both sides, because everything that follows from it there is only talking, a few steps from one to the other. So
-- nobody is taken out of Uldaman before that's done, or before you've said that you want to go, and then the pointer leads through Ironforge.

local _, BN = ...

local Level = BN.Level
local find, sub = string.find, string.sub

local ULDAMAN, LAST = 70, 2748          -- its map, and Archaedas
local BOSS, TITLE = "Archaedas", "The Platinum Discs"
local LORE, MAGELLAS = 2278, 2279       -- the quest that begins and ends in there, and the one for Ironforge
local FROM, TOP = 40, 57                -- below 40 the game doesn't give it to anybody, and above 57 a quest of level 47 hardly brings anything
local PAGES = 40                        -- the keeper has something to say on so many pages at most
local WHY = "Worth a lot of experience, and it's done in here."
local OTHERS = { "Thunder Bluff", "Pitons", "Donnerfels", "Trueno" } -- who reads one of these words has the other side's quest in front of him

-- The way through Ironforge: a quest, who has it, and who wants it. Of two potions the healing one is taken. What comes after these is far away, in Tanaris.
local WHO = {
  magellas = { name = "High Explorer Magellas", id = 5387, map = 0, x = -4667, y = -1266 },
  dinita = { name = "Dinita Stonemantle", id = 7292, map = 0, x = -4882, y = -982 },
  karnik = { name = "Historian Karnik", id = 2916, map = 0, x = -4632, y = -1327 },
}
local CHAIN = { { id = MAGELLAS, to = WHO.magellas }, { id = 2439, from = WHO.magellas, to = WHO.dinita, pick = 1 }, { id = 2963, from = WHO.magellas, to = WHO.karnik, level = 45, title = "Portents of Uldum" } }

local Discs = {}

BN.Discs = Discs

local died                              -- when Archaedas has fallen
local no = false                        -- you want to go, until you're out of there
local pages = 0                         -- how many the keeper has turned
local said = {}                         -- the lines that were clicked for that
local wrong                             -- which one of the two on the discs' list is the other side's
local chosen                            -- the one on that list that was opened last

local function Done(id)
  return Level.QuestDone({ { id }, "" })
end

local function Has(id)
  return BN.Quest(id)
end

local function Fits()
  local level = UnitLevel("player")

  return level >= FROM and level <= TOP
end

function Discs.For(dungeon)
  return dungeon ~= nil and dungeon.id == ULDAMAN and Fits() and not Done(LORE)
end

local function Here()
  local here = BN.InDungeon()

  return here ~= nil and here.id == ULDAMAN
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

local function No()
  no = true
  Level.Look()
  BN.Changed()
end

-- what the pointer says in there, or nil when there's nothing to do
function Discs.View()
  if not Here() then
    died, no, pages, said, wrong, chosen = nil, false, 0, {}, nil, nil

    return nil
  elseif no or not Dead() or not Fits() then
    return nil
  end

  local lore = Has(LORE)
  local view

  if lore and lore.done then
    view = { title = "Use the discs again", line = "the quest is turned in right there", note = WHY }
  elseif lore then
    view = { title = "Talk to the keeper at the discs", line = "until he has nothing more to say", note = "I click through it for you." }
  elseif not Done(LORE) then
    view = { title = "Use the Discs of Norgannon", line = "in the chamber behind Archaedas", note = WHY }
  elseif not Has(MAGELLAS) and not Done(MAGELLAS) then
    view = { title = "Use the discs once more", line = "for the quest that leads to Ironforge", note = "The rest is only talking, in Ironforge." }
  end

  if view then
    view.step = "contracts"
    view.button = { "Leave without it", No, "Goes on without the quests of the discs. Nobody takes you out of here before that." }
  end

  return view
end

-- Where the chain in Ironforge is: its step, and whether you have that quest already. Only when you've begun with it.
local function At()
  if not Fits() or BN.me.nodiscs or not (Has(MAGELLAS) or BN.me.discs) then
    return nil
  end

  for _, step in ipairs(CHAIN) do
    if not Done(step.id) then
      -- too low for what comes next: then it ends here
      return UnitLevel("player") >= (step.level or 0) and (Has(step.id) or step.from) and step or nil, Has(step.id)
    end
  end
end

-- outside: the way through Ironforge
function Discs.Carry()
  if IsInInstance() then
    return nil
  end

  local step, quest = At()

  if not step then
    return nil
  end

  local who = quest and step.to or step.from
  local target = { name = who.name, map = who.map, x = who.x, y = who.y }

  BN.me.discs = true

  return { step = "contracts", title = step.id == MAGELLAS and "Bring the discs to Ironforge" or BN.Speak("Talk to %s", who.name), line = step.id == MAGELLAS and who.name .. " wants to see them" or "in Ironforge",
    note = "A few quests in a row, and all of them are only talking.", target = BN.Walk(target) and target or nil, button = Level.Trip(target), other = { "Skip it", function()
      BN.me.nodiscs = true
      Level.Look()
      BN.Changed()
    end, "Goes on without it. The quest stays in your log." } }
end

-- the number of whoever has the window open, or nil
local function Whose()
  local guid = UnitGUID("npc")

  return type(guid) == "string" and tonumber(sub(guid, 9, 12), 16) or nil
end

-- is the open window about the other side's quest?
local function Theirs()
  local text = (GetQuestText and GetQuestText() or "") .. " " .. (GetObjectiveText and GetObjectiveText() or "")

  for _, word in ipairs(OTHERS) do
    if find(text, word, 1, true) then
      return true
    end
  end

  return false
end

-- Is this one of their quests? In there it can only be one of them, whatever it's called in your language. In Ironforge it's the one that this person has or wants. The step has what isn't to be taken from a list, and
-- which reward it should be.
function Discs.Is(title)
  if not Fits() then
    return nil
  end

  if Here() then
    if no or not Dead() or title ~= TITLE and UnitIsPlayer("npc") then
      return nil
    end

    for _, id in ipairs({ LORE, MAGELLAS }) do
      if not Done(id) and (id == LORE or not Has(id)) then
        return { { id }, "", skip = id == MAGELLAS and wrong or nil, open = function(index) chosen = index end }
      end
    end

    return nil
  end

  local step, quest = At()

  if step and Whose() == (quest and step.to or step.from).id then
    return { { step.id }, "", pick = step.pick }
  end
end

-- The other side's quest has the same name, so only its text tells them apart. That one is put back, and the next click takes the other. Asked by Level.lua when a quest is offered.
function Discs.NotThis()
  if not (Here() and not no and Done(LORE) and not Has(MAGELLAS) and not Done(MAGELLAS) and Theirs()) then
    return false
  end

  wrong = chosen or 1
  DeclineQuest()
  BN.Say("That was the quest for Thunder Bluff. Click the discs once more, and it's the one for Ironforge.")

  return true
end

-- The keeper has a line to click on each page, and only the last one counts for the quest. On a page with several of them it's one that wasn't clicked yet, so that he doesn't begin again and again.
local function Turn(...)
  for index = 1, select("#", ...), 2 do
    local line = select(index, ...)

    if line and not said[line] then
      said[line] = true

      return (index + 1) / 2
    end
  end

  return 1
end

BN.On("GOSSIP_SHOW", function()
  local lore = Level.On() and BN.opt.quests and Here() and not no and Has(LORE)

  if lore and not lore.done and pages < PAGES and GetNumGossipOptions() > 0 and GetNumGossipAvailableQuests() == 0 then
    pages = pages + 1
    SelectGossipOption(Turn(GetGossipOptions()))
  end
end)

BN.On("COMBAT_LOG_EVENT_UNFILTERED", function(_, event, _, _, _, guid)
  if (event == "UNIT_DIED" or event == "PARTY_KILL") and type(guid) == "string" and tonumber(sub(guid, 9, 12), 16) == LAST then
    died = GetTime()
  end
end)
