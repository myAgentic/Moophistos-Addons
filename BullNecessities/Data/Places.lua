-- Dungeons with their doors, made by a script from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0).

local _, BN = ...

-- number of the map: name, other names of it, continent, x and y of the door, the level from which it goes well, expansion (0, 1 or 2),
-- and what helps to find it
BN.DUNGEONS = {
  [389] = { "Ragefire Chasm", "", 1, 1818, -4427, 13, 0 },
  [36] = { "The Deadmines", "Deadmines", 0, -11068, 1529, 15, 0, "The portal is at the entrance of the barn" },
  [43] = { "Wailing Caverns", "", 1, -754, -2213, 15, 0 },
  [33] = { "Shadowfang Keep", "", 0, -229, 1576, 16, 0 },
  [34] = { "The Stockade", "Stormwind Stockade|Stormwind Stockades", 0, -8762, 849, 20, 0 },
  [48] = { "Blackfathom Deeps", "", 1, 4252, 757, 20, 0 },
  [90] = { "Gnomeregan", "", 0, -5161, 940, 24, 0 },
  [47] = { "Razorfen Kraul", "", 1, -4457, -1656, 23, 0 },
  [189] = { "Scarlet Monastery", "", 0, 2924, -798, 28, 0 },
  [129] = { "Razorfen Downs", "", 1, -4667, -2537, 35, 0 },
  [70] = { "Uldaman", "", 0, -6054, -2955, 36, 0 },
  [209] = { "Zul'Farrak", "", 1, -6773, -2890, 42, 0 },
  [349] = { "Maraudon", "", 1, -1182, 2862, 42, 0 },
  [109] = { "Sunken Temple", "The Temple of Atal'Hakkar", 0, -10163, -3999, 46, 0 },
  [230] = { "Blackrock Depths", "", 0, -7177, -938, 48, 0 },
  [229] = { "Blackrock Spire", "Lower Blackrock Spire|Upper Blackrock Spire", 0, -7518, -1239, 53, 0 },
  [429] = { "Dire Maul", "", 1, -3730, 934, 54, 0 },
  [289] = { "Scholomance", "", 0, 1282, -2549, 55, 0 },
  [329] = { "Stratholme", "", 0, 3392, -3397, 55, 0, "On Ebonhold the Service Entrance is the main gate" },
  [543] = { "Hellfire Ramparts", "Hellfire Citadel: Ramparts", 530, -366, 3088, 59, 1 },
  [542] = { "The Blood Furnace", "Hellfire Citadel: The Blood Furnace", 530, -307, 3171, 60, 1 },
  [547] = { "The Slave Pens", "Coilfang: The Slave Pens", 530, 746, 7015, 61, 1 },
  [546] = { "The Underbog", "Coilfang: The Underbog", 530, 783, 6742, 62, 1 },
  [557] = { "Mana-Tombs", "Auchindoun: Mana-Tombs|Mana Tombs", 530, -3068, 4943, 63, 1 },
  [558] = { "Auchenai Crypts", "Auchindoun: Auchenai Crypts", 530, -3362, 5237, 64, 1 },
  [560] = { "Old Hillsbrad Foothills", "The Escape From Durnhold", 1, -8326, -4047, 65, 1 },
  [556] = { "Sethekk Halls", "Auchindoun: Sethekk Halls", 530, -3362, 4650, 66, 1 },
  [545] = { "The Steamvault", "Coilfang: The Steamvault", 530, 818, 6951, 68, 1 },
  [555] = { "Shadow Labyrinth", "Auchindoun: Shadow Labyrinth", 530, -3656, 4943, 68, 1 },
  [540] = { "The Shattered Halls", "Hellfire Citadel: The Shattered Halls", 530, -310, 3092, 68, 1 },
  [554] = { "The Mechanar", "Tempest Keep: The Mechanar", 530, 2861, 1545, 68, 1 },
  [553] = { "The Botanica", "Tempest Keep: The Botanica", 530, 3419, 1479, 68, 1 },
  [552] = { "The Arcatraz", "Tempest Keep: The Arcatraz", 530, 3315, 1326, 68, 1 },
  [269] = { "The Black Morass", "Opening of the Dark Portal", 1, -8777, -4157, 68, 1 },
  [585] = { "Magisters' Terrace", "Magister's Terrace", 530, 12879, -7349, 68, 1 },
  [574] = { "Utgarde Keep", "", 571, 1257, -4854, 68, 2 },
  [576] = { "The Nexus", "", 571, 3903, 6986, 69, 2 },
  [601] = { "Azjol-Nerub", "", 571, 3668, 2175, 70, 2 },
  [619] = { "Ahn'kahet: The Old Kingdom", "Ahn'kahet", 571, 3639, 2027, 71, 2 },
  [600] = { "Drak'Tharon Keep", "", 571, 4775, -2017, 72, 2 },
  [608] = { "The Violet Hold", "Violet Hold", 571, 5675, 481, 73, 2 },
  [604] = { "Gundrak", "", 571, 6700, -4666, 74, 2 },
  [599] = { "Halls of Stone", "", 571, 8922, -963, 75, 2 },
  [602] = { "Halls of Lightning", "", 571, 9189, -1390, 77, 2 },
  [578] = { "The Oculus", "", 571, 3870, 6984, 77, 2 },
  [575] = { "Utgarde Pinnacle", "", 571, 1226, -4862, 77, 2 },
  [595] = { "The Culling of Stratholme", "", 1, -8759, -4470, 77, 2 },
  [650] = { "Trial of the Champion", "", 571, 8563, 792, 78, 2 },
  [632] = { "The Forge of Souls", "", 571, 5679, 1995, 78, 2 },
  [658] = { "Pit of Saron", "", 571, 5584, 2003, 78, 2 },
  [668] = { "Halls of Reflection", "", 571, 5627, 1957, 78, 2 },
}

-- Raids: number of the map -> name, continent, x and y of the door, and what helps to find it
BN.RAIDS = {
  [533] = { "Naxxramas", 571, 3681, -1280 },
  [616] = { "The Eye of Eternity", 571, 3870, 6984 },
  [615] = { "The Obsidian Sanctum", 571, 3443, 261 },
  [532] = { "Karazhan", 0, -11102, -1998 },
  [565] = { "Gruul's Lair", 530, 3557, 5083 },
  [544] = { "Magtheridon's Lair", 530, -310, 3079 },
  [409] = { "Molten Core", 0, -7511, -1036 },
  [603] = { "Ulduar", 571, 9364, -1113 },
  [548] = { "Serpentshrine Cavern", 530, 844, 6865 },
  [550] = { "Tempest Keep", 530, 3087, 1365 },
  [469] = { "Blackwing Lair", 0, -7518, -1239, "Through Blackrock Spire" },
  [249] = { "Onyxia's Lair", 1, -4769, -3752 },
  [568] = { "Zul'Aman", 530, 6852, -8009 },
  [309] = { "Zul'Gurub", 0, -11916, -1236 },
  [631] = { "Icecrown Citadel", 571, 5772, 2063 },
  [534] = { "Mount Hyjal", 1, -8159, -4156 },
  [564] = { "Black Temple", 530, -3672, 319 },
  [509] = { "Ruins of Ahn'Qiraj", 1, -8425, 1509 },
  [531] = { "Temple of Ahn'Qiraj", 1, -8230, 2005 },
  [724] = { "The Ruby Sanctum", 571, 3608, 186 },
  [580] = { "Sunwell Plateau", 530, 12551, -6775 },
}

-- number of the map -> its parts: the dungeon finder's number, the name, x and y of the door
BN.WINGS = {
  [189] = {
    { 18, "Scarlet Monastery Graveyard", 2924, -798 },
    { 165, "Scarlet Monastery Library", 2860, -825 },
    { 163, "Scarlet Monastery Armory", 2878, -839 },
    { 164, "Scarlet Monastery Cathedral", 2925, -821 },
  },
  [349] = {
    { 26, "Maraudon Orange Crystals", -1484, 2618 },
    { 272, "Maraudon Purple Crystals", -1182, 2862 },
    { 273, "Maraudon Pristine Waters", -1182, 2862 },
  },
  [230] = {
    { 30, "Blackrock Depths Prison", -7177, -938 },
    { 276, "Blackrock Depths Upper City", -7177, -938 },
  },
  [229] = {
    { 32, "Lower Blackrock Spire", -7518, -1239 },
    { 44, "Upper Blackrock Spire", -7518, -1239 },
  },
  [429] = {
    { 34, "Dire Maul East", -3730, 934 },
    { 36, "Dire Maul West", -3838, 1250 },
    { 38, "Dire Maul North", -3521, 1069 },
  },
}

-- The quests of the leveling guide: { numbers (one for each side), title, who gives it { name, continent, x, y }, who takes it back }
BN.CHAINS = {
  arena = {
    { { 9962 }, "The Ring of Blood: Brokentoe", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
    { { 9967 }, "The Ring of Blood: The Blue Brothers", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
    { { 9970 }, "The Ring of Blood: Rokdar the Sundered Lord", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
    { { 9972 }, "The Ring of Blood: Skra'gath", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
    { { 9973 }, "The Ring of Blood: The Warmaul Champion", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
    { { 9977 }, "The Ring of Blood: The Final Challenge", { "Gurgthock", 530, -722, 7932 }, { "Wodin the Troll-Servant", 530, -720, 7932 } },
  },
  north = {
    { { 11672 }, "Enlistment Day", { "Recruitment Officer Blythe", 571, 2300, 5236 }, { "General Arlos", 571, 2106, 5304 } },
    { { 11727 }, "A Time for Heroes", { "General Arlos", 571, 2106, 5304 }, { "Sergeant Hammerhill", 571, 2223, 5322 } },
    { { 11585, 11586 }, "Hellscream's Vigil", { "Warsong Recruitment Officer", 571, 2823, 6172 }, { "Garrosh Hellscream", 571, 2838, 6187 } },
    { { 11595, 11596, 11597 }, "The Defense of Warsong Hold", { "High Overlord Saurfang", 571, 2835, 6182 }, { "Overlord Razgor", 571, 2785, 6081 } },
  },
  dalaran = {
    { { 12791, 12794 }, "The Magical Kingdom of Dalaran", { "Magistrix Kaelana", 571, 2838, 6173 }, { "Archmage Celindra", 571, 5808, 585 } },
    { { 12790 }, "Learning to Leave and Return: the Magical Way", { "Archmage Celindra", 571, 5808, 585 }, { "Archmage Celindra", 571, 5808, 585 } },
  },
  last = {
    { { 11598 }, "Taking Back Mightstone Quarry", { "Overlord Razgor", 571, 2785, 6081 }, { "Overlord Razgor", 571, 2785, 6081 } },
    { { 11614 }, "Untold Truths", { "Shadowstalker Barthus", 571, 2782, 6081 }, { "Shadowstalker Luther", 571, 2896, 6264 } },
    { { 11615 }, "Nerub'ar Secrets", { "Shadowstalker Luther", 571, 2896, 6264 }, { "Shadowstalker Barthus", 571, 2782, 6081 } },
    { { 11616 }, "Message to Hellscream", { "Shadowstalker Barthus", 571, 2782, 6081 }, { "Garrosh Hellscream", 571, 2838, 6187 } },
    { { 11618 }, "Reinforcements Incoming...", { "Garrosh Hellscream", 571, 2838, 6187 }, { "Shadowstalker Ickoris", 571, 2875, 6376 } },
  },
}
