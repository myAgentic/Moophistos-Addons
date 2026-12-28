-- Some dungeons have parts with doors of their own, on one map and with one name: Scarlet Monastery is a Graveyard, a Library, an Armory and a
-- Cathedral. A contract is about one of them, "Kill every boss of Scarlet Monastery - Cathedral", and the dungeon finder brings you into any of
-- them. Which one you're in is told by the server's number of it, by the door that you've come in, by the name of the place that you stand in, or by its bosses. The server can have one number and one list
-- of bosses for the whole map. Then both say the first part, wherever you are. So that alone is only a guess, and nobody is taken out of a dungeon because of it.

local _, BN = ...

local find, lower = string.find, string.lower

-- The finder's number -> what a text says when it means this part, its bosses, places in it, and a short name. Numbers, names and doors are in
-- Data/Places.lua.
local KNOWN = {
  -- Scarlet Monastery
  [18] = { { "graveyard" }, { "Interrogator Vishas", "Bloodmage Thalnos", "Azshir the Sleepless", "Fallen Champion", "Ironspine", "Headless Horseman" },
    { "Chamber of Atonement", "Forlorn Cloister", "Honor's Tomb" }, "SM Graveyard" },
  [165] = { { "library" }, { "Houndmaster Loksey", "Arcanist Doan" }, { "Huntsman's Cloister", "Gallery of Treasures", "Athenaeum" }, "SM Library" },
  [163] = { { "armory", "armoury" }, { "Herod" }, { "Training Grounds", "Footman's Armory", "Crusader's Armory", "Hall of Champions" }, "SM Armory" },
  [164] = { { "cathedral" }, { "High Inquisitor Fairbanks", "Scarlet Commander Mograine", "High Inquisitor Whitemane" }, { "Chapel Gardens", "Crusader's Chapel" }, "SM Cathedral" },
  -- Maraudon
  [26] = { { "orange" }, { "Noxxion", "Razorlash" } },
  [272] = { { "purple" }, { "Lord Vyletongue", "Meshlok the Harvester" } },
  [273] = { { "pristine waters" }, { "Celebras the Cursed", "Landslide", "Tinkerer Gizlock", "Rotgrip", "Princess Theradras" } },
  -- Blackrock Depths
  [30] = { { "prison", "detention" }, { "High Interrogator Gerstahn", "Lord Roccor", "Houndmaster Grebmar", "Bael'Gar", "Lord Incendius" } },
  [276] = { { "upper city" }, { "General Angerforge", "Golem Lord Argelmach", "Ambassador Flamelash", "Magmus", "Emperor Dagran Thaurissan" } },
  -- Blackrock Spire
  [32] = { { "lower" }, { "Highlord Omokk", "Shadow Hunter Vosh'gajin", "War Master Voone", "Mother Smolderweb", "Urok Doomhowl", "Quartermaster Zigris",
    "Halycon", "Gizrul the Slavener", "Overlord Wyrmthalak" } },
  [44] = { { "upper" }, { "Pyroguard Emberseer", "Solakar Flamewreath", "Goraluk Anvilcrack", "Warchief Rend Blackhand", "The Beast", "Lord Valthalak",
    "General Drakkisath" } },
  -- Dire Maul
  [34] = { { "east" }, { "Pusillin", "Zevrim Thornhoof", "Hydrospawn", "Lethtendris", "Alzzin the Wildshaper", "Isalien" } },
  [36] = { { "west" }, { "Tendris Warpwood", "Illyanna Ravenoak", "Magister Kalendris", "Tsu'zee", "Immol'thar", "Prince Tortheldrin" } },
  [38] = { { "north" }, { "Guard Mol'dar", "Stomper Kreeg", "Guard Fengus", "Guard Slip'kik", "Captain Kromcrush", "Cho'Rush the Observer", "King Gordok" } },
  -- Stratholme
  [40] = { { "main gate" }, { "The Unforgiven", "Hearthsinger Forresten", "Timmy the Cruel", "Malor the Zealous", "Cannon Master Willey", "Archivist Galford",
    "Balnazzar", "Grand Crusader Dathrohan", "Risen Hammersmith", "Skul", "Postmaster Malown" }, { "King's Square", "Market Row", "Festival Lane", "Crusaders' Square", "The Scarlet Bastion",
    "The Crimson Throne", "The Hall of Lights", "The Hoard" }, "Stratholme Main" },
  [274] = { { "service" }, { "Baroness Anastari", "Nerub'enkan", "Maleki the Pallid", "Magistrate Barthilas", "Ramstein the Gorger", "Baron Rivendare",
    "Lord Aurius Rivendare", "Stonespine" }, { "Elders' Square", "Elder's Square", "Alonsus Chapel", "The Gauntlet", "Slaughter Square", "The Slaughter House" }, "Stratholme Service" } }

-- Where each part begins, for its first door and any others: north, west, in yards. Parts that begin at the same place aren't in here.
local DOORS = { [18] = { 1689, 1053 }, [163] = { 1611, -323 }, [164] = { 856, 1322 }, [165] = { 255, -209 }, [26] = { 1020, -458 }, [272] = { 753, -617 }, [273] = { 496, 17 },
  [34] = { 44, -155, -201, -329, 9, -837 }, [36] = { -63, 160, 32, 159 }, [38] = { 255, -16 }, [40] = { 3395, -3380 }, [274] = { 3593, -3647 } }
local NEAR = 70                         -- so many yards from a door you've come in there

local made = {}
local told                              -- { id, wing }: what you've answered for this visit, 0 when it's not the one that was asked for
local seen                              -- { id, wing, sure }: what has been found out in this visit

-- The parts of a dungeon, or nil. A part is a dungeon, too, but with a name, a door and bosses of its own.
function BN.Wings(dungeon)
  local list = dungeon and dungeon.id and not dungeon.wing and BN.WINGS[dungeon.id]

  if not list then
    return nil
  elseif not made[dungeon.id] then
    local wings = {}

    for index, one in ipairs(list) do
      local bosses = {}

      for _, name in ipairs(KNOWN[one[1]][2]) do
        bosses[BN.Plain(name)] = true
      end

      wings[index] = setmetatable({ wing = index, number = one[1], name = one[2], x = one[3], y = one[4], bosses = bosses, whole = dungeon,
        short = KNOWN[one[1]][4] }, { __index = dungeon })
    end

    made[dungeon.id] = wings
  end

  return made[dungeon.id]
end

-- The part that a text is about: "Scarlet Monastery - Cathedral", or one that names a boss. nil when it names none, or several. sure: the text is
-- about this dungeon, so a word like "north" means its northern part.
function BN.WingIn(text, dungeon, sure)
  local found

  text = lower(text or "")

  for _, wing in ipairs(BN.Wings(dungeon) or {}) do
    local known = KNOWN[wing.number]
    local fits = false

    for _, word in ipairs(sure and known[1] or {}) do
      fits = fits or find(text, word, 1, true) ~= nil
    end

    for _, name in ipairs(known[2]) do
      fits = fits or find(text, lower(name), 1, true) ~= nil
    end

    if fits and found then
      return nil
    end

    found = fits and wing or found
  end

  return found
end

-- The first number of a dungeon can also mean the whole map, the others only mean one thing.
local function Numbered(wings)
  for index, wing in ipairs(wings) do
    if index > 1 and wing.number == BN.entered then
      return wing
    end
  end
end

-- the part whose door is right here
local function Door(wings)
  local north, west = nil, nil

  if type(_G.EbonholdGetPlayerPosition) == "function" then
    north, west = _G.EbonholdGetPlayerPosition()
  end

  for _, wing in ipairs(type(north) == "number" and type(west) == "number" and wings or {}) do
    local doors = DOORS[wing.number] or {}

    for index = 1, #doors, 2 do
      if (doors[index] - north) ^ 2 + (doors[index + 1] - west) ^ 2 < NEAR ^ 2 then
        return wing
      end
    end
  end
end

-- by what the server says about it: its name and its bosses
local function Look(dungeon, wings)
  local name, bosses = BN.BossList()
  local found = BN.WingIn(name, dungeon, true)

  for _, boss in ipairs(not found and bosses or {}) do
    for _, wing in ipairs(wings) do
      if wing.bosses[BN.Plain(boss.name)] then
        -- the bosses of several parts say nothing
        if found and found ~= wing then
          return nil
        end

        found = wing
      end
    end
  end

  return found
end

-- the same by the place where you stand, "Huntsman's Cloister"
local function Place(wings)
  for _, wing in ipairs(wings) do
    for _, name in ipairs(KNOWN[wing.number][3] or {}) do
      if GetSubZoneText() == name or GetMinimapZoneText() == name then
        return wing
      end
    end
  end
end

-- The part of this dungeon that you're in, or nil when nobody knows
function BN.WingHere(dungeon)
  local wings = BN.Wings(dungeon)

  if not wings then
    return nil
  elseif told and told.id == dungeon.id then
    return wings[told.wing] or setmetatable({ wing = 0, name = "another part", short = "this", whole = dungeon }, { __index = dungeon })
  elseif not seen or seen.id ~= dungeon.id or not seen.sure then
    local sure = Numbered(wings) or Door(wings) or Place(wings)
    local wing = sure or Look(dungeon, wings)

    seen = wing and { id = dungeon.id, wing = wing.wing, sure = sure ~= nil or wing.wing > 1 } or nil
  end

  return seen and wings[seen.wing] or nil
end

-- is that only a guess?
function BN.WingGuessed(dungeon)
  return dungeon ~= nil and not told and seen ~= nil and seen.id == dungeon.id and not seen.sure
end

-- your answer to "Is this Scarlet Monastery Cathedral?"
function BN.TellWing(wing, right)
  told = { id = wing.id, wing = right and wing.wing or 0 }
  BN.Changed()
end

BN.On("PLAYER_ENTERING_WORLD", function()
  told, seen = nil, nil
end)
