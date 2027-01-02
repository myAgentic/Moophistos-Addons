-- What the call board's profession contracts ask for besides what Data/Crafts.lua has, in the same form: recipes, what goes into them, and who sells it. Made by data/crafts/wanted.py from AzerothCore's
-- database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0), the recipes are facts of the game 3.3.5a. None of it is confirmed on Ebonhold.

local _, BN = ...

local data = BN.CRAFTS

for spell, text in pairs({
  [2165] = "leatherworking;115;130;2313;1;;t100:0:250:61.62.63;2319:4,2320:1;;Medium Armor Kit",
  [2337] = "alchemy;85;125;858;1;;t55:0:1000:66.67.68;118:1,2450:1;;Lesser Healing Potion",
  [2795] = "cooking;60;100;2888;1;4;b2889:40;2886:1;;Beer Basted Boar Ribs",
  [3370] = "cooking;120;160;3662;1;4;b3678:80;2924:1;;Crocolisk Steak",
  [7181] = "alchemy;175;215;1710;1;;t155:0:5000:66.67;3357:1,3356:1,3372:1;;Greater Healing Potion",
  [9921] = "blacksmithing;200;210;7965;1;;t200:0:2500:58.59.60;7912:1,4306:1;;Solid Weightstone",
  [14810] = "enchanting;195;235;11290;1;;t175:0:3000:95.96;11291:1,11135:1,11137:1;8;Greater Mystic Wand",
  [15906] = "cooking;225;250;12217;1;4;b12239:200;12037:1,4402:1;;Dragonbreath Chili",
  [24801] = "cooking;310;335;20452;1;4;q8307:1;20424:1;;Smoked Desert Dumplings",
  [25124] = "enchanting;55;75;20744;1;;b20758:45;10940:2,17034:1,3371:1;6;Minor Wizard Oil",
  [25126] = "enchanting;210;230;20746;1;;b20753:200;11137:3,17035:2,3372:1;8;Lesser Wizard Oil",
  [25129] = "enchanting;310;330;20749;1;;b20756:300;14344:2,4625:3,18256:1;10;Brilliant Wizard Oil",
  [28905] = "jewelcrafting;305;345;23095;1;;t305:0:10000:111.112;23077:1;-20824;Bold Blood Garnet",
  [29656] = "blacksmithing;350;360;23529;1;;b23618:350;23446:1,22573:2;;Adamantite Sharpening Stone",
  [50963] = "leatherworking;400;405;38376;1;;t395:0:80000:63.64;38425:4;;Heavy Borean Armor Kit",
}) do
  data.recipes[spell] = text
end

for id, thing in pairs({
  [118] = { "c2330", "Minor Healing Potion" },
  [858] = { "", "Lesser Healing Potion" },
  [1710] = { "", "Greater Healing Potion" },
  [2313] = { "", "Medium Armor Kit" },
  [2886] = { "k", "Crag Boar Rib" },
  [2888] = { "", "Beer Basted Boar Ribs" },
  [2889] = { "", "Recipe: Beer Basted Boar Ribs" },
  [2924] = { "k", "Crocolisk Meat" },
  [3662] = { "", "Crocolisk Steak" },
  [3678] = { "", "Recipe: Crocolisk Steak" },
  [4402] = { "k", "Small Flame Sac" },
  [4625] = { "n", "Firebloom" },
  [7965] = { "", "Solid Weightstone" },
  [11290] = { "", "Greater Mystic Wand" },
  [12037] = { "k", "Mystery Meat" },
  [12217] = { "", "Dragonbreath Chili" },
  [12239] = { "", "Recipe: Dragonbreath Chili" },
  [14344] = { "x", "Large Brilliant Shard" },
  [17034] = { "v", "Maple Seed" },
  [17035] = { "v", "Stranglethorn Seed" },
  [20424] = { "k", "Sandworm Meat" },
  [20452] = { "", "Smoked Desert Dumplings" },
  [20744] = { "", "Minor Wizard Oil" },
  [20746] = { "", "Lesser Wizard Oil" },
  [20749] = { "", "Brilliant Wizard Oil" },
  [20753] = { "", "Formula: Lesser Wizard Oil" },
  [20756] = { "", "Formula: Brilliant Wizard Oil" },
  [20758] = { "", "Formula: Minor Wizard Oil" },
  [23095] = { "", "Bold Blood Garnet" },
  [23529] = { "", "Adamantite Sharpening Stone" },
  [23618] = { "", "Plans: Adamantite Sharpening Stone" },
  [38376] = { "", "Heavy Borean Armor Kit" },
}) do
  data.things[id] = thing
end

data.tools[10] = { 22461, 16207, 22462, 22463, 44451, 44452 }

-- who sells it: somebody whom Data/Crafts.lua knows already gets these on top
local known = {}

for _, shop in ipairs(data.shops) do
  known[shop[1]] = shop
end

for _, shop in ipairs({
  { "A;0;-8606;377;301;Kendor Kabonka", ".2889.3678." },
  { "A;0;-9541;-716;30;Dawn Brightstar", ".17034.17035." },
  { "H;0;-10429;-3273;38;Thultazor", ".17034.17035." },
  { "A;0;-8865;632;301;Keldric Boucher", ".17034.17035." },
  { "A;0;-8864;626;301;Kyra Boucher", ".17034.17035." },
  { "A;0;-8995;948;301;Charys Yserian", ".17034.17035." },
  { "A;0;-8951;899;301;Owen Vaughn", ".17034.17035." },
  { "A;0;-8856;805;301;Jessara Cordell", ".20753.20758." },
  { "A;0;-8519;798;301;Brother Cassius", ".17034.17035." },
  { "A;0;-3704;-735;40;Falkan Armonis", ".17034.17035." },
  { "A;0;-10532;-1226;34;Alyssa Eva", ".17034.17035." },
  { "A;0;-1545;-1837;16;Deneb Walker", ".17034.17035." },
  { "H;1;-1120;47;362;Nata Dawnstrider", ".20753.20758." },
  { "H;1;1745;-4318;321;Horthus", ".17034.17035." },
  { "H;1;1847;-4326;321;Hagrus", ".17034.17035." },
  { "H;1;1918;-4436;321;Kithas", ".20753.20758." },
  { "H;1;1891;-4322;321;Magenius", ".17034.17035." },
  { "H;1;-428;-2585;11;Hula'mahi", ".17034.17035." },
  { "H;1;-4448;254;121;Tarhus", ".17034.17035." },
  { "A;0;-859;-560;24;Jaysin Lanyda", ".17034.17035." },
  { "A;1;9800;2528;381;Alaindia", ".17034.17035." },
  { "A;1;-4317;3293;121;Jadenvis Seawatcher", ".17034.17035." },
  { "A;1;2810;-317;43;Llana", ".17034.17035." },
  { "H;1;911;921;81;Jeeda", ".17034.17035." },
  { "A;1;10171;2580;381;Cyroen", ".17034.17035." },
  { "A;1;10134;2318;381;Vaean", ".20753.20758." },
  { "H;0;1628;205;20;Thomas Mordan", ".17034.17035." },
  { "H;0;1777;79;20;Hannah Akeley", ".17034.17035." },
  { "H;0;1488;275;20;Thaddeus Webb", ".20753.20758." },
  { "H;1;-5456;-2420;61;Montarr", ".17034.17035." },
  { "H;1;-3117;-2902;141;Ogg'marr", ".12239." },
  { "A;1;-3835;-4463;141;Helenia Olden", ".12239." },
  { "A;0;-4865;-865;27;Barim Jurgenstaad", ".17034.17035." },
  { "A;0;-4716;-961;27;Ginny Longberry", ".17034.17035." },
  { "A;0;-4801;-1196;27;Tilli Thistlefuzz", ".20753.20758." },
  { "H;0;244;1643;21;Lilly", ".20753.20758." },
  { "H;0;-635;1187;21;Leo Sarn", ".20753.20758." },
  { "H;1;-1232;137;362;Chepi", ".17034.17035." },
  { "H;1;-3096;-2891;141;Balai Lok'Wein", ".17034.17035." },
  { "H;0;-542;-4609;26;Mystic Yayo'jin", ".17034.17035." },
  { "AH;0;-11850;1259;37;Rin'wosho the Trader", ".20756." },
  { "AH;1;-6818;842;261;Khur Hornstriker", ".17034.17035." },
  { "AH;1;-6881;727;261;Kania", ".20753.20758." },
  { "AH;1;4823;-4496;281;Vi'el", ".17034.17035." },
  { "H;530;9572;-7061;480;Zalle", ".17034.17035." },
  { "H;530;9615;-7236;480;Velanni", ".17034.17035." },
  { "H;530;9954;-7251;480;Lyna", ".20753.20758." },
  { "A;530;-4055;-11540;464;Musal", ".17034.17035." },
  { "A;530;-3893;-11488;464;Egomis", ".20753.20758." },
  { "A;530;-3698;-11485;464;Bildine", ".17034.17035." },
  { "A;530;-783;2758;465;Magus Zabraxis", ".17034.17035." },
  { "AH;530;-199;5491;467;Fedryen Swiftspear", ".23618." },
  { "A;530;331;6075;467;Noraani", ".17034.17035." },
  { "A;530;974;7403;467;Timothy Daniels", ".17034.17035." },
  { "H;530;125;5164;467;Lorti", ".17034.17035." },
  { "H;530;242;2837;465;Felannia", ".20753.20758." },
  { "A;530;-796;2770;465;Johan Barnes", ".20753.20758." },
  { "H;530;9250;-7256;462;Erilia", ".20753.20758." },
  { "A;530;146;4280;465;Vodesiin", ".17034.17035." },
  { "AH;530;-2325;5557;481;Yurial Soulwater", ".20753.20758." },
  { "AH;530;4190;3024;479;Dealer Malij", ".20753.20758." },
  { "AH;530;4205;3017;479;Asarnan", ".20753.20758." },
  { "AH;530;-2093;5309;481;Madame Ruby", ".20753.20758." },
  { "AH;530;-2090;5290;481;Fantei", ".17034.17035." },
  { "AH;530;-3523;4938;478;Provisioner Tsaalt", ".17034.17035." },
  { "AH;1;-8519;-4624;161;Bortega", ".17034.17035." },
  { "AH;530;2955;1782;479;Sab'aoth", ".17034.17035." },
  { "AH;530;2308;7263;475;Mingo", ".17034.17035." },
  { "AH;530;6737;-7611;463;Provisioner Ameenah", ".17034.17035." },
  { "AH;571;3844;-1948;490;Ameenah", ".17034.17035." },
  { "H;571;3836;1597;488;Alys Vol'tyr", ".17034.17035.20753.20758." },
  { "A;571;4114;5263;486;Mistie Flitterdawn", ".17034.17035." },
  { "A;571;1459;-3270;491;Tinky Stabberson", ".17034.17035." },
  { "A;571;608;-4924;491;Helen Fairchild", ".17034.17035." },
  { "H;571;462;-4652;491;Stephan Franks", ".17034.17035." },
  { "H;571;3253;-688;488;Bradley Towns", ".17034.17035.20753.20758." },
  { "A;571;3654;-723;488;Lexey Brevig", ".17034.17035." },
  { "A;571;3485;2012;488;Modoru", ".17034.17035.20753.20758." },
  { "A;571;3402;-2791;490;Yolanda Haymer", ".17034.17035." },
  { "AH;571;3650;5877;486;Librarian Erickson", ".20753.20758." },
  { "AH;571;5837;731;510;Ildine Sorrowspear", ".20753.20758." },
  { "A;0;-8420;1299;301;Engineer Kurtis Paddock", ".17034.17035." },
  { "AH;571;5913;554;510;Darahir", ".17034.17035." },
  { "AH;571;5760;741;510;Hagatha Moorehead", ".17034.17035." },
  { "H;571;5591;-685;510;Alanura Firecloud", ".17034.17035." },
  { "A;571;5074;-603;510;Miura Brightweaver", ".17034.17035." },
  { "AH;571;8354;2806;492;Sarhule the Risen", ".17034.17035." },
  { "AH;571;6173;-65;492;Supply Officer Thalmers", ".17034.17035." },
  { "AH;571;6386;454;492;Quartermaster Vaskess", ".17034.17035." },
  { "AH;530;-2092;5635;481;Aelthin", ".17034.17035." },
  { "AH;530;-2125;5411;481;Enchantress Andiala", ".17034.17035.20753.20758." },
  { "AH;530;-1738;5629;481;Alchemist Kanhu", ".17034." },
  { "AH;530;-1859;5658;481;Zurii", ".20753.20758." },
  { "AH;571;8450;843;492;Julie Osworth", ".17034.17035." },
}) do
  local one = known[shop[1]]

  if one then
    one[2] = one[2] .. string.sub(shop[2], 2)
  else
    data.shops[#data.shops + 1] = shop
  end
end

-- a quest that teaches one: its name, its level, and who has it: side; continent; x; y; zone; name
data.quests = {
  [8307] = { "Desert Recipe", 54, "AH;1;-6868;730;261;Calandrath" },
}

-- recipes that somebody only sells to people with a good name there: Honored, and with whom
data.honored = { [20756] = "Zandalar Tribe", [23618] = "Cenarion Expedition" }

BN.FARMS[#BN.FARMS + 1] = { "board", "For the call board",
  { 20424, "Sandworm Meat", "261;55;56;39;9;531;177;Dredge Striker" },
  { 4402, "Small Flame Sac", "40;24;27;9.6;16;645;427;Crimson Whelp~Flamesnorting Whelp~Lost Whelp", "38;34;36;9.6;13;140;617;Adolescent Whelp~Dreaming Whelp", "141;39;40;13.1;12;459;668;Searing Hatchling~Searing Whelp", "17;41;43;12.9;14;828;323;Scalding Whelp" },
  { 2924, "Crocolisk Meat", "11;9;11;41.4;9;639;94;Dreadmaw Crocolisk", "4;9;11;41.4;9;350;263;Dreadmaw Crocolisk", "35;14;15;44;13;558;383;Loch Crocolisk", "40;25;26;6.9;7;173;267;Giant Wetlands Crocolisk" },
  { 2886, "Crag Boar Rib", "27;5;7;100;16;460;637;Crag Boar" },
}
