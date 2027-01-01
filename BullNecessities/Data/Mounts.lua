-- Every mount of the original game 3.3.5a and how one got it there, for the Moodex. Made by data/mounts.py from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0).

local _, BN = ...

-- what there's to say about a place. The lines below have its number, beginning with 0.
BN.MOUNT_NOTES = {
  "With all three of his drakes alive.",
  "Only there when you reach him in time.",
  "Without any help from the four keepers.",
  "He's rare and flies around up there, so it takes luck and patience.",
  "Somebody has to summon him: in the original game that was a druid with the quest for the swift flight form.",
  "From the creatures on the way to the bosses. It only runs in there.",
  "You have to be exalted with the Wintersaber Trainers.",
  "You have to be exalted with Netherwing.",
  "A quest for each day, and it takes 20 of them.",
  "The last step after Shadowmourne.",
  "From the bag for the daily quests of the Hyldnir.",
  "He sells an egg that hatches after a week.",
  "From the schools of fish in Northrend.",
  "From the chest at the end, with all 50 attempts left.",
  "Your class trainer teaches it.",
  "It came with a card of the trading card game.",
  "It was a present for guests of BlizzCon.",
  "It was a present for bringing a friend to the game.",
  "It was sold in Blizzard's shop.",
  "For the best arena teams at the end of a season.",
  "The original game took it off the vendors long ago.",
  "It was in the last chest of a fast run through Zul'Aman, until patch 3.0.",
  "The original game took it out of this achievement with patch 3.1.",
  "Only for those who rang the gong when the gates of Ahn'Qiraj opened.",
  "Your first quests as a death knight bring it.",
  "You need the profession to ride it, too.",
  "The seals come from the daily quests of the Argent Tournament.",
}

-- A mount: spell, creature, name, how it moves (g ground, f flies, b both, s swims), percent that it's faster (0: that follows your riding), side, class, level, its items, and where it's from, with ~ in between. Each of
-- those, with ^ in between: kind (V vendor, D drop, Q quest, A achievement, C crafted, E event, P player against player, K class, T cards and presents, G gone), who, where (map, x, y, the side that he's on and his name when there are several, D and the map of a dungeon, or for an achievement the side that it's for),
-- price (g gold, h honor, a arena points, i item x how many x its name), reputation:standing (for E the event, for C the skill), chance in percent, mode (h heroic, or 10, 25, 10h, 25h), and the number of a note.
BN.MOUNTS = [==[
458|284|Brown Horse|g|60|A||20|5656|V^^0,-9455,-1385,A,Katie Hunter;0,-3646,-744,A,Unger Statforth;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g1^^^^
470|308|Black Stallion|g|60|A||20|2411|V^^0,-3646,-744,A,Unger Statforth^g1^^^^
472|307|Pinto|g|60|A||20|2414|V^^0,-9455,-1385,A,Katie Hunter;0,-3646,-744,A,Unger Statforth;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g1^^^^
580|358|Timber Wolf|g|60|H||20|1132|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g1^^^^
5784|304|Felsteed|g|60||WARLOCK|20||K^^^^^^^14
6648|4269|Chestnut Mare|g|60|A||20|5655|V^^0,-9455,-1385,A,Katie Hunter;0,-3646,-744,A,Unger Statforth;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g1^^^^
6653|4271|Dire Wolf|g|60|H||20|5665|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g1^^^^
6654|4272|Brown Wolf|g|60|H||20|5668|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g1^^^^
6777|4710|Gray Ram|g|60|A||20|5864|V^^0,-5537,-1324,A,Veron Amberstill^g1^^^^
6898|4777|White Ram|g|60|A||20|5873|V^^0,-5537,-1324,A,Veron Amberstill^g1^^^^
6899|4779|Brown Ram|g|60|A||20|5872|V^^0,-5537,-1324,A,Veron Amberstill^g1^^^^
8394|6074|Striped Frostsaber|g|60|A||20|8631|V^^1,10130,2533,A,Lelanai^g1^^^^
8395|6075|Emerald Raptor|g|60|H||20|8588|V^^1,-858,-4883,H,Zjolnir^g1^^^^
10789|7687|Spotted Frostsaber|g|60|A||20|8632|V^^1,10130,2533,A,Lelanai^g1^^^^
10793|7690|Striped Nightsaber|g|60|A||20|8629|V^^1,10130,2533,A,Lelanai^g1^^^^
10796|7707|Turquoise Raptor|g|60|H||20|8591|V^^1,-858,-4883,H,Zjolnir^g1^^^^
10799|7708|Violet Raptor|g|60|H||20|8592|V^^1,-858,-4883,H,Zjolnir^g1^^^^
10873|7739|Red Mechanostrider|g|60|A||20|8563|V^^0,-5452,-617,A,Milli Featherwhistle^g1^^^^
10969|7749|Blue Mechanostrider|g|60|A||20|8595|V^^0,-5452,-617,A,Milli Featherwhistle^g1^^^^
13819|9158|Warhorse|g|60|A|PALADIN|20||K^^^^^^^14
15779|10179|White Mechanostrider Mod B|g|100|A||40|13326|G^^^^^^^20
16055|7322|Black Nightsaber|g|100|A||40|12303|G^^^^^^^20
16056|10322|Ancient Frostsaber|g|100|A||40|12302|G^^^^^^^20
16080|4270|Red Wolf|g|100|H||40|12330|G^^^^^^^20
16081|359|Winter Wolf|g|100|H||40|12351|G^^^^^^^20
16082|306|Palomino|g|100|A||40|12354|G^^^^^^^20
16083|305|White Stallion|g|100|A||40|12353|G^^^^^^^20
16084|7704|Mottled Red Raptor|g|100|H||40|8586|G^^^^^^^20
17229|11021|Winterspring Frostsaber|g|100|A||40|13086|V^^1,8067,-3862,A,Rivern Frostwind^g100^^^^6
17450|7706|Ivory Raptor|g|100|H||40|13317|G^^^^^^^20
17453|11147|Green Mechanostrider|g|60|A||20|13321|V^^0,-5452,-617,A,Milli Featherwhistle^g1^^^^
17454|10180|Unpainted Mechanostrider|g|60|A||20|13322|V^^0,-5452,-617,A,Milli Featherwhistle^g1^^^^
17459|11150|Icy Blue Mechanostrider Mod A|g|100|A||40|13327|G^^^^^^^20
17460|4778|Frost Ram|g|100|A||40|13329|G^^^^^^^20
17461|4780|Black Ram|g|100|A||40|13328|G^^^^^^^20
17462|11153|Red Skeletal Horse|g|60|H||20|13331|V^^0,2250,328,H,Zachariah Post^g1^^^^
17463|11154|Blue Skeletal Horse|g|60|H||20|13332|V^^0,2250,328,H,Zachariah Post^g1^^^^
17464|11155|Brown Skeletal Horse|g|60|H||20|13333|V^^0,2250,328,H,Zachariah Post^g1^^^^
17465|11156|Green Skeletal Warhorse|g|100|H||40|13334|V^^0,2250,328,H,Zachariah Post^g10^^^^
17481|30542|Rivendare's Deathcharger|g|100|||40|13335|D^Baron Rivendare^D329^^^1^^
18989|12149|Gray Kodo|g|60|H||20|15277|V^^1,-2280,-392,H,Harb Clawhoof^g1^^^^
18990|11689|Brown Kodo|g|60|H||20|15290|V^^1,-2280,-392,H,Harb Clawhoof^g1^^^^
18991|12151|Green Kodo|g|100|H||40|15292|G^^^^^^^20
18992|12148|Teal Kodo|g|100|H||40|15293|G^^^^^^^20
22717|14332|Black War Steed|g|100|A||40|18241,29468|P^^0,-8754,401,A,Lieutenant Karter^h50000^^^^
22718|14333|Black War Kodo|g|100|H||40|18247,29466|P^^1,1634,-4264,H,Raider Bork^h50000^^^^
22719|14334|Black Battlestrider|g|100|A||40|18243,29465|P^^0,-8754,401,A,Lieutenant Karter^h50000^^^^
22720|14335|Black War Ram|g|100|A||40|18244,29467|P^^0,-8754,401,A,Lieutenant Karter^h50000^^^^
22721|14330|Black War Raptor|g|100|H||40|18246,29472|P^^1,1634,-4264,H,Raider Bork^h50000^^^^
22722|14331|Red Skeletal Warhorse|g|100|H||40|18248,29470|P^^1,1634,-4264,H,Raider Bork^h50000^^^^
22723|14336|Black War Tiger|g|100|A||40|18242,29471|P^^0,-8754,401,A,Lieutenant Karter^h50000^^^^
22724|14329|Black War Wolf|g|100|H||40|18245,29469|P^^1,1634,-4264,H,Raider Bork^h50000^^^^
23161|14505|Dreadsteed|g|100||WARLOCK|40||K^^^^^^^14
23214|14565|Charger|g|100|A|PALADIN|40||K^^^^^^^14
23219|14555|Swift Mistsaber|g|100|A||40|18767|V^^1,10130,2533,A,Lelanai^g10^^^^
23221|14556|Swift Frostsaber|g|100|A||40|18766|V^^1,10130,2533,A,Lelanai^g10^^^^
23222|14551|Swift Yellow Mechanostrider|g|100|A||40|18774|V^^0,-5452,-617,A,Milli Featherwhistle^g10^^^^
23223|14552|Swift White Mechanostrider|g|100|A||40|18773|V^^0,-5452,-617,A,Milli Featherwhistle^g10^^^^
23225|14553|Swift Green Mechanostrider|g|100|A||40|18772|V^^0,-5452,-617,A,Milli Featherwhistle^g10^^^^
23227|14559|Swift Palomino|g|100|A||40|18776|V^^0,-9455,-1385,A,Katie Hunter;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g10^^^^
23228|14560|Swift White Steed|g|100|A||40|18778|V^^0,-9455,-1385,A,Katie Hunter;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g10^^^^
23229|14561|Swift Brown Steed|g|100|A||40|18777|V^^0,-9455,-1385,A,Katie Hunter;0,-784,-603,A,Merideth Carlson;1,-3836,-4398,A,Gregor MacVince^g10^^^^
23238|14546|Swift Brown Ram|g|100|A||40|18786|V^^0,-5537,-1324,A,Veron Amberstill^g10^^^^
23239|14548|Swift Gray Ram|g|100|A||40|18787|V^^0,-5537,-1324,A,Veron Amberstill^g10^^^^
23240|14547|Swift White Ram|g|100|A||40|18785|V^^0,-5537,-1324,A,Veron Amberstill^g10^^^^
23241|14545|Swift Blue Raptor|g|100|H||40|18788|V^^1,-858,-4883,H,Zjolnir^g10^^^^
23242|14543|Swift Olive Raptor|g|100|H||40|18789|V^^1,-858,-4883,H,Zjolnir^g10^^^^
23243|14544|Swift Orange Raptor|g|100|H||40|18790|V^^1,-858,-4883,H,Zjolnir^g10^^^^
23246|14558|Purple Skeletal Warhorse|g|100|H||40|18791|V^^0,2250,328,H,Zachariah Post^g10^^^^
23247|14542|Great White Kodo|g|100|H||40|18793|V^^1,-2280,-392,H,Harb Clawhoof^g10^^^^
23248|14550|Great Gray Kodo|g|100|H||40|18795|V^^1,-2280,-392,H,Harb Clawhoof^g10^^^^
23249|14549|Great Brown Kodo|g|100|H||40|18794|V^^1,-2280,-392,H,Harb Clawhoof^g10^^^^
23250|14540|Swift Brown Wolf|g|100|H||40|18796|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g10^^^^
23251|14539|Swift Timber Wolf|g|100|H||40|18797|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g10^^^^
23252|14541|Swift Gray Wolf|g|100|H||40|18798|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g10^^^^
23338|14602|Swift Stormsaber|g|100|A||40|18902|V^^1,10130,2533,A,Lelanai^g10^^^^
23509|14744|Frostwolf Howler|g|100|H||40|19029|P^^0,394,-976,H,Jekyll Flandring^h50000^^^^
23510|14745|Stormpike Battle Charger|g|100|A||40|19030|P^^0,-24,-321,A,Thanthaldis Snowgleam^h50000^^^^
24242|15090|Swift Razzashi Raptor|g|100|||40|19872|D^Bloodlord Mandokir^D309^^^2^^
24252|15104|Swift Zulian Tiger|g|100|||40|19902|D^High Priest Thekal^D309^^^2^^
25953|15666|Blue Qiraji Battle Tank|g|100|||40|21218|D^^D531^^^^^5
26054|15716|Red Qiraji Battle Tank|g|100|||40|21321|D^^D531^^^^^5
26055|15714|Yellow Qiraji Battle Tank|g|100|||40|21324|D^^D531^^^^^5
26056|15715|Green Qiraji Battle Tank|g|100|||40|21323|D^^D531^^^^^5
26656|15711|Black Qiraji Battle Tank|g|100|||40|21176|G^Bang a Gong!^^^^^^23
30174|17266|Riding Turtle|s|0|||1|23720|T^^^^^^^15
32235|18360|Golden Gryphon|f|150|A||60|25470|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g50^^^^
32239|18357|Ebon Gryphon|f|150|A||60|25471|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g50^^^^
32240|18359|Snowy Gryphon|f|150|A||60|25472|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g50^^^^
32242|18406|Swift Blue Gryphon|f|280|A||70|25473|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g100^^^^
32243|18363|Tawny Wind Rider|f|150|H||60|25474|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g50^^^^
32244|18364|Blue Wind Rider|f|150|H||60|25475|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g50^^^^
32245|18365|Green Wind Rider|f|150|H||60|25476|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g50^^^^
32246|18377|Swift Red Wind Rider|f|280|H||70|25477|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g100^^^^
32289|18376|Swift Red Gryphon|f|280|A||70|25527|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g100^^^^
32290|18375|Swift Green Gryphon|f|280|A||70|25528|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g100^^^^
32292|18362|Swift Purple Gryphon|f|280|A||70|25529|V^^530,-4003,2156,A,Brunn Flamebeard;571,5834,570,,Mei Francis;530,-674,2741,A,Grunda Bronzewing;571,2281,5177,A,Durgan Thunderbeak^g100^^^^
32295|18378|Swift Green Wind Rider|f|280|H||70|25531|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g100^^^^
32296|18380|Swift Yellow Wind Rider|f|280|H||70|25532|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g100^^^^
32297|18379|Swift Purple Wind Rider|f|280|H||70|25533|V^^530,-3028,2625,H,Dama Wildmane;571,5834,570,,Mei Francis;530,80,2721,H,Bana Wildmane;571,2769,6140,H,Tohfo Skyhoof^g100^^^^
33660|19281|Swift Pink Hawkstrider|g|100|H||40|28936|V^^530,9244,-7496,H,Winaestra^g10^^^^
34406|19658|Brown Elekk|g|60|A||20|28481|V^^530,-3972,-11928,A,Torallius the Pack Handler^g1^^^^
34767|20030|Summon Charger|g|100|H|PALADIN|40||K^^^^^^^14
34769|20029|Summon Warhorse|g|60|H|PALADIN|20||K^^^^^^^14
34790|20149|Dark War Talbuk|g|100|||40|29228|P^^530,-1520,7927,H,Coreiel;530,-1522,7927,A,Aldraan^i26045x100xHalaa_Battle_Token i26044x20xHalaa_Research_Token^^^^
34795|19280|Red Hawkstrider|g|60|H||20|28927|V^^530,9244,-7496,H,Winaestra^g1^^^^
34896|20072|Cobalt War Talbuk|g|100|||40|29102,29227|V^^530,-2726,7282,A,Trader Narasu^g100^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g100^The Mag'har:7^^^
34897|20151|White War Talbuk|g|100|||40|29103,29231|V^^530,-2726,7282,A,Trader Narasu^g100^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g100^The Mag'har:7^^^
34898|20152|Silver War Talbuk|g|100|||40|29104,29229|V^^530,-2726,7282,A,Trader Narasu^g100^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g100^The Mag'har:7^^^
34899|20150|Tan War Talbuk|g|100|||40|29105,29230|V^^530,-2726,7282,A,Trader Narasu^g100^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g100^The Mag'har:7^^^
35018|20217|Purple Hawkstrider|g|60|H||20|29222|V^^530,9244,-7496,H,Winaestra^g1^^^^
35020|20220|Blue Hawkstrider|g|60|H||20|29220|V^^530,9244,-7496,H,Winaestra^g1^^^^
35022|20222|Black Hawkstrider|g|60|H||20|29221|V^^530,9244,-7496,H,Winaestra^g1^^^^
35025|20224|Swift Green Hawkstrider|g|100|H||40|29223|V^^530,9244,-7496,H,Winaestra^g10^^^^
35027|20223|Swift Purple Hawkstrider|g|100|H||40|29224|V^^530,9244,-7496,H,Winaestra^g10^^^^
35028|20225|Swift Warstrider|g|100|H||40|29225,34129|P^^1,1634,-4264,H,Raider Bork^h50000^^^^
35710|20846|Gray Elekk|g|60|A||20|29744|V^^530,-3972,-11928,A,Torallius the Pack Handler^g1^^^^
35711|20847|Purple Elekk|g|60|A||20|29743|V^^530,-3972,-11928,A,Torallius the Pack Handler^g1^^^^
35712|20849|Great Green Elekk|g|100|A||40|29746|V^^530,-3972,-11928,A,Torallius the Pack Handler^g10^^^^
35713|20848|Great Blue Elekk|g|100|A||40|29745|V^^530,-3972,-11928,A,Torallius the Pack Handler^g10^^^^
35714|20850|Great Purple Elekk|g|100|A||40|29747|V^^530,-3972,-11928,A,Torallius the Pack Handler^g10^^^^
36702|21354|Fiery Warhorse|g|100|||40|30480|D^Attumen the Huntsman^D532^^^1^^
37015|21510|Swift Nether Drake|f|310|||70|30609|P^Arena, season 1^^^^^^19
39315|22510|Cobalt Riding Talbuk|g|100|||40|31829,31830|V^^530,-2726,7282,A,Trader Narasu^g70^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g70^The Mag'har:7^^^
39316|22511|Dark Riding Talbuk|g|100|||40|28915|P^^530,-1520,7927,H,Coreiel;530,-1522,7927,A,Aldraan^i26045x70xHalaa_Battle_Token i26044x15xHalaa_Research_Token^^^^
39317|22512|Silver Riding Talbuk|g|100|||40|31831,31832|V^^530,-2726,7282,A,Trader Narasu^g70^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g70^The Mag'har:7^^^
39318|22513|Tan Riding Talbuk|g|100|||40|31833,31834|V^^530,-2726,7282,A,Trader Narasu^g70^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g70^The Mag'har:7^^^
39319|22514|White Riding Talbuk|g|100|||40|31835,31836|V^^530,-2726,7282,A,Trader Narasu^g70^Kurenai:7^^^~V^^530,-1322,7342,H,Provisioner Nasela^g70^The Mag'har:7^^^
39798|22958|Green Riding Nether Ray|f|280|||70|32314|V^^530,-3384,3611,,Grella^g200^Sha'tari Skyguard:7^^^
39800|22976|Red Riding Nether Ray|f|280|||70|32317|V^^530,-3384,3611,,Grella^g200^Sha'tari Skyguard:7^^^
39801|22975|Purple Riding Nether Ray|f|280|||70|32316|V^^530,-3384,3611,,Grella^g200^Sha'tari Skyguard:7^^^
39802|22977|Silver Riding Nether Ray|f|280|||70|32318|V^^530,-3384,3611,,Grella^g200^Sha'tari Skyguard:7^^^
39803|22978|Blue Riding Nether Ray|f|280|||70|32319|V^^530,-3384,3611,,Grella^g200^Sha'tari Skyguard:7^^^
40192|18545|Ashes of Al'ar|f|310|||70|32458|D^Kael'thas Sunstrider^D550^^^2^^
41252|23408|Raven Lord|g|100|||40|32768|D^Anzu^D556^^^0.93^h^4
41513|23455|Onyx Netherwing Drake|f|280|||70|32857|Q^Onyxien the Onyx Netherwing Drake^530,-1639,5253^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
41514|23456|Azure Netherwing Drake|f|280|||70|32858|Q^Suraku the Azure Netherwing Drake^530,-1641,5263^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
41515|23460|Cobalt Netherwing Drake|f|280|||70|32859|Q^Jorus the Cobalt Netherwing Drake^530,-1622,5247^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
41516|23458|Purple Netherwing Drake|f|280|||70|32860|Q^Malfas the Purple Netherwing Drake^530,-1633,5243^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
41517|23457|Veridian Netherwing Drake|f|280|||70|32861|Q^Zoya the Veridian Netherwing Drake^530,-1642,5276^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
41518|23459|Violet Netherwing Drake|f|280|||70|32862|Q^Voranaku the Violet Netherwing Drake^530,-1623,5273^^^^^7~V^^530,-5099,618,,Drake Dealer Hurlunk^g200^^^^7
42776|24003|Spectral Tiger|g|60|||20|33224,49283|T^^^^^^^15
42777|24004|Swift Spectral Tiger|g|100|||40|33225,49284|T^^^^^^^15
43688|24379|Amani War Bear|g|100|||70|33809|G^^D568^^^^^21
43899|23588|Brewfest Ram|g|60|||20|33976|G^Brewfest^^^^^^20
43900|24368|Swift Brewfest Ram|g|100|||40|33977|E^Coren Direbrew^D230^^Brewfest^4^^
43927|24488|Cenarion War Hippogryph|f|280|||70|33999|V^^530,-199,5491,,Fedryen Swiftspear^g2000^Cenarion Expedition:7^^^
44151|24654|Turbo-Charged Flying Machine|f|280|||70|34061|C^Engineering^^^375^^^25
44153|24653|Flying Machine|f|150|||60|34060|C^Engineering^^^300^^^25
44744|24743|Merciless Nether Drake|f|310|||70|34092|P^Arena, season 2^^^^^^19
46197|26192|X-51 Nether-Rocket|f|150|||60|35225,49285|T^^^^^^^15
46199|26164|X-51 Nether-Rocket X-TREME|f|280|||70|35226,49286|T^^^^^^^15
46628|26131|Swift White Hawkstrider|g|100|||40|35513|D^Kael'thas Sunstrider^D585^^^5^h^
47977|23966|Magic Broom|b|0|||10|37011|E^Headless Horseman^D189^^Hallow's End^20^^
48025|27153|Headless Horseman's Mount|b|0|||20|37012|E^Headless Horseman^D189^^Hallow's End^1^^
48027|26439|Black War Elekk|g|100|A||40|35906|P^^0,-8754,401,A,Lieutenant Karter^h50000^^^^
48778|28302|Acherus Deathcharger|g|100||DEATHKNIGHT|55||K^^^^^^^24
49193|27637|Vengeful Nether Drake|f|310|||70|37676|P^Arena, season 3^^^^^^19
49322|27684|Swift Zhevra|g|100|||40|37719|T^^^^^^^17
49379|27707|Great Brewfest Kodo|g|100|||40|37828|E^Coren Direbrew^D230^^Brewfest^4^^
51412|28363|Big Battle Bear|g|100|||40|38576,49282|T^^^^^^^15
54729|29582|Winged Steed of the Ebon Blade|f|0||DEATHKNIGHT|60|40775|V^^0,2366,-5681,,Dread Commander Thalanor^g1000^^^^
54753|29596|White Polar Bear|g|100|||40|40777,43962|Q^Gretta the Arbiter^571,7088,-1777^^^1^^10
55531|29929|Mechano-hog|g|100|H||40|41508|C^Engineering^^^450^^^
58615|31124|Brutal Nether Drake|f|310|||70|43516|P^Arena, season 4^^^^^^19
58983|31319|Big Blizzard Bear|g|0|||20|43599|T^^^^^^^16
59567|31694|Azure Drake|f|280|||70|43952|D^Malygos^D616^^^1^^
59568|31695|Blue Drake|f|280|||70|43953|D^Ley-Guardian Eregos^D578^^^5^h^
59569|31717|Bronze Drake|f|280|||70|43951|D^Infinite Corruptor^D595^^^^h^1
59570|31697|Red Drake|f|280|||70|43955|V^^571,3592,265,,Cielstrasza^g2000^The Wyrmrest Accord:7^^^
59571|31698|Twilight Drake|f|280|||70|43954|D^Sartharion^D615^^^^25^0
59650|31778|Black Drake|f|280|||70|43986|D^Sartharion^D615^^^^10^0
59785|31849|Black War Mammoth|g|100|A||40|43956|P^^571,5100,2840,A,Knight Dameron^i43228x300xStone_Keeper's_Shard^^^^
59788|31850|Black War Mammoth|g|100|H||40|44077|P^^571,5100,2840,H,Stone Guard Mukar^i43228x300xStone_Keeper's_Shard^^^^
59791|31851|Wooly Mammoth|g|100|A||40|44230|V^^571,5834,570,,Mei Francis^i40752x200xEmblem_of_Heroism^^^^
59793|31852|Wooly Mammoth|g|100|H||40|44231|V^^571,5834,570,,Mei Francis^i40752x200xEmblem_of_Heroism^^^^
59797|31854|Ice Mammoth|g|100|H||40|44080|V^^571,7285,-2865,,Lillehoff^g1000^The Sons of Hodir:6^^^
59799|31855|Ice Mammoth|g|100|A||40|43958|V^^571,7285,-2865,,Lillehoff^g1000^The Sons of Hodir:6^^^
59961|31902|Red Proto-Drake|f|280|||70|44160|A^2136:Glory of the Hero^^^^^^
59976|31912|Black Proto-Drake|f|310|||70|44164|G^Glory of the Raider (25 player)^^^^^^22
59996|32151|Blue Proto-Drake|f|280|||70|44151|D^Skadi the Ruthless^D575^^^1.5^h^
60002|32153|Time-Lost Proto-Drake|f|280|||70|44168|D^Time-Lost Proto Drake^571,6821,-1801;571,6551,-672;571,6880,-399;571,8546,-1879^^^^^3
60021|32156|Plagued Proto-Drake|f|310|||70|44175|G^Glory of the Raider (10 player)^^^^^^22
60024|32157|Violet Proto-Drake|f|310|||70|44177|A^2144:What A Long, Strange Trip It's Been^A^^^^^~A^2145:What A Long, Strange Trip It's Been^H^^^^^
60025|32158|Albino Drake|f|280|||70|44178|A^2143:Leading the Cavalry^^^^^^
60114|32206|Armored Brown Bear|g|100|A||40|44225|V^^571,5834,570,,Mei Francis^g750^^^^
60116|32207|Armored Brown Bear|g|100|H||40|44226|V^^571,5834,570,,Mei Francis^g750^^^^
60118|32203|Black War Bear|g|100|A||40|44223|A^614:For The Alliance!^A^^^^^
60119|32205|Black War Bear|g|100|H||40|44224|A^619:For The Horde!^H^^^^^
60424|32286|Mekgineer's Chopper|g|100|A||40|44413|C^Engineering^^^450^^^
61229|32335|Armored Snowy Gryphon|f|280|A||70|44689|V^^571,5834,570,,Mei Francis^g2000^^^^
61230|32336|Armored Blue Wind Rider|f|280|H||70|44690|V^^571,5834,570,,Mei Francis^g2000^^^^
61294|32562|Green Proto-Drake|f|280|||70|44707|V^^571,5658,4551,,Geen^g3^The Oracles:6^2^^11
61309|33030|Magnificent Flying Carpet|f|280|||70|44558|C^Tailoring^^^425^^^25
61425|32633|Traveler's Tundra Mammoth|g|100|A||40|44235|V^^571,5834,570,,Mei Francis^g20000^^^^
61447|32640|Traveler's Tundra Mammoth|g|100|H||40|44234|V^^571,5834,570,,Mei Francis^g20000^^^^
61451|33029|Flying Carpet|f|150|||60|44554|C^Tailoring^^^300^^^25
61465|31862|Grand Black War Mammoth|g|100|A||40|43959|D^Archavon, Emalon, Koralon, Toravon^D624^^^0.5^^
61467|31861|Grand Black War Mammoth|g|100|H||40|44083|D^Archavon, Emalon, Koralon, Toravon^D624^^^0.5^^
61469|31857|Grand Ice Mammoth|g|100|H||40|44086|V^^571,7285,-2865,,Lillehoff^g10000^The Sons of Hodir:7^^^
61470|31858|Grand Ice Mammoth|g|100|A||40|43961|V^^571,7285,-2865,,Lillehoff^g10000^The Sons of Hodir:7^^^
61996|31239|Blue Dragonhawk|f|280|||70|44843|A^2536:Mountain o' Mounts^A^^^^^
61997|32944|Red Dragonhawk|f|280|||70|44842|A^2537:Mountain o' Mounts^H^^^^^
63232|33297|Stormwind Steed|g|100|A||40|45125|V^^571,8625,650,A,Corporal Arthur Flew^i44990x100xChampion's_Seal^^^^26
63635|33299|Darkspear Raptor|g|100|H||40|45593|V^^571,8404,672,H,Samamba^i44990x100xChampion's_Seal^^^^26
63636|33408|Ironforge Ram|g|100|A||40|45586|V^^571,8616,644,A,Derrick Brindlebeard^i44990x100xChampion's_Seal^^^^26
63637|33298|Darnassian Nightsaber|g|100|A||40|45591|V^^571,8627,661,A,Rook Hawkfist^i44990x100xChampion's_Seal^^^^26
63638|33301|Gnomeregan Mechanostrider|g|100|A||40|45589|V^^571,8605,645,A,Rillie Spindlenut^i44990x100xChampion's_Seal^^^^26
63639|33416|Exodar Elekk|g|100|A||40|45590|V^^571,8620,669,A,Irisee^i44990x100xChampion's_Seal^^^^26
63640|33409|Orgrimmar Wolf|g|100|H||40|45595|V^^571,8409,652,H,Freka Bloodaxe^i44990x100xChampion's_Seal^^^^26
63641|33300|Thunder Bluff Kodo|g|100|H||40|45592|V^^571,8402,662,H,Doru Thunderhorn^i44990x100xChampion's_Seal^^^^26
63642|33418|Silvermoon Hawkstrider|g|100|H||40|45596|V^^571,8428,656,H,Trellis Morningsun^i44990x100xChampion's_Seal^^^^26
63643|33414|Forsaken Warhorse|g|100|H||40|45597|V^^571,8419,650,H,Eliza Killian^i44990x100xChampion's_Seal^^^^26
63796|33848|Mimiron's Head|f|310|||70|45693|D^Yogg-Saron^D603^^^^25^2
63844|33857|Argent Hippogryph|f|280|||70|45725|V^^571,8625,650,A,Corporal Arthur Flew;571,8616,644,A,Derrick Brindlebeard;571,8409,652,H,Freka Bloodaxe;571,8404,672,H,Samamba;571,8419,650,H,Eliza Killian;571,8402,662,H,Doru Thunderhorn;571,8428,656,H,Trellis Morningsun;571,8605,645,A,Rillie Spindlenut;571,8627,661,A,Rook Hawkfist;571,8620,669,A,Irisee^i44990x150xChampion's_Seal^^^^26
63956|33892|Ironbound Proto-Drake|f|310|||70|45801|A^2958:Glory of the Ulduar Raider (25 player)^^^^^^
63963|33904|Rusted Proto-Drake|f|310|||70|45802|A^2957:Glory of the Ulduar Raider (10 player)^^^^^^
64657|34155|White Kodo|g|60|H||20|46100|V^^1,-2280,-392,H,Harb Clawhoof^g1^^^^
64658|356|Black Wolf|g|60|H||20|46099|V^^1,2159,-4654,H,Ogunaro Wolfrunner^g1^^^^
64659|34156|Venomhide Ravasaur|g|100|H||40|46102|Q^They Grow Up So Fast^1,-7784,-2101,H^^^^^8
64731|34187|Sea Turtle|s|0|||0|46109|D^^^^^0.01^^12
64927|34225|Deadly Gladiator's Frost Wyrm|f|310|||70|46708|P^Arena, season 5^^^^^^19
64977|34238|Black Skeletal Horse|g|60|H||20|46308|V^^0,2250,328,H,Zachariah Post^g1^^^^
65439|34425|Furious Gladiator's Frost Wyrm|f|310|||70|46171|P^Arena, season 6^^^^^^19
65637|34551|Great Red Elekk|g|100|A||40|46745,46756|V^^571,8620,669,A,Irisee^g500 i44990x5xChampion's_Seal^^^^26
65638|34550|Swift Moonsaber|g|100|A||40|46744,46759|V^^571,8627,661,A,Rook Hawkfist^g500 i44990x5xChampion's_Seal^^^^26
65639|34556|Swift Red Hawkstrider|g|100|H||40|46751,46761|V^^571,8428,656,H,Trellis Morningsun^g500 i44990x5xChampion's_Seal^^^^26
65640|34557|Swift Gray Steed|g|100|A||40|46752,46758|V^^571,8625,650,A,Corporal Arthur Flew^g500 i44990x5xChampion's_Seal^^^^26
65641|34558|Great Golden Kodo|g|100|H||40|46750,46755|V^^571,8402,662,H,Doru Thunderhorn^g500 i44990x5xChampion's_Seal^^^^26
65642|34553|Turbostrider|g|100|A||40|46747,46763|V^^571,8605,645,A,Rillie Spindlenut^g500 i44990x5xChampion's_Seal^^^^26
65643|34554|Swift Violet Ram|g|100|A||40|46748,46762|V^^571,8616,644,A,Derrick Brindlebeard^g500 i44990x5xChampion's_Seal^^^^26
65644|34549|Swift Purple Raptor|g|100|H||40|46743,46760|V^^571,8404,672,H,Samamba^g500 i44990x5xChampion's_Seal^^^^26
65645|34552|White Skeletal Warhorse|g|100|H||40|46746,46764|V^^571,8419,650,H,Eliza Killian^g500 i44990x5xChampion's_Seal^^^^26
65646|34555|Swift Burgundy Wolf|g|100|H||40|46749,46757|V^^571,8409,652,H,Freka Bloodaxe^g500 i44990x5xChampion's_Seal^^^^26
65917|34655|Magic Rooster|g|0|||40|46778,49290|T^^^^^^^15
66087|35147|Silver Covenant Hippogryph|f|280|||70|46813|V^^571,8608,669,A,Hiren Loresong^i44990x150xChampion's_Seal^The Silver Covenant:7^^^26
66088|35148|Sunreaver Dragonhawk|f|280|||70|46814|V^^571,8427,668,H,Vasarin Redmorn^i44990x150xChampion's_Seal^The Sunreavers:7^^^26
66090|33840|Quel'dorei Steed|g|100|A||40|46815|V^^571,8608,669,A,Hiren Loresong^i44990x100xChampion's_Seal^The Silver Covenant:7^^^26
66091|33841|Sunreaver Hawkstrider|g|100|H||40|46816|V^^571,8427,668,H,Vasarin Redmorn^i44990x100xChampion's_Seal^The Sunreavers:7^^^26
66846|35169|Ochre Skeletal Warhorse|g|100|H||40|47101|V^^0,2250,328,H,Zachariah Post^g10^^^^
66847|35168|Striped Dawnsaber|g|60|A||20|47100|V^^1,10130,2533,A,Lelanai^g1^^^^
66906|35179|Argent Charger|g|100||PALADIN|40|47179|V^^571,8459,1090,,Dame Evniki Kapsalis^i44990x100xChampion's_Seal^^^^26
67336|35362|Relentless Gladiator's Frost Wyrm|f|310|||70|47840|P^Arena, season 7^^^^^^19
67466|35445|Argent Warhorse|g|100|||40|47180|V^^571,8459,1090,,Dame Evniki Kapsalis^i44990x100xChampion's_Seal^^^^26
68056|35809|Swift Horde Wolf|g|100|H||40|49046|D^^D649^^^^25h^13
68057|35808|Swift Alliance Steed|g|100|A||40|49044|D^^D649^^^^25h^13
68187|35876|Crusader's White Warhorse|g|100|A||40|49096|A^4156:A Tribute to Immortality^A^^^^^
68188|35878|Crusader's Black Warhorse|g|100|H||40|49098|A^4079:A Tribute to Immortality^H^^^^^
69395|36837|Onyxian Drake|f|310|||70|49636|D^Onyxia^D249^^^1^10^~D^Onyxia^D249^^^2^25^
71342|38204|Big Love Rocket|b|0|||80|50250|E^Apothecary Hummel^D33^^Love is in the Air^0.03^^
71810|38361|Wrathful Gladiator's Frost Wyrm|f|310|||70|50435|P^Arena, season 8^^^^^^19
72286|38545|Invincible|b|0|||20|50818|D^The Lich King^D631^^^^25h^
72807|38695|Icebound Frostbrood Vanquisher|f|310|||70|51955|A^4603:Glory of the Icecrown Raider (25 player)^^^^^^
72808|38778|Bloodbathed Frostbrood Vanquisher|f|310|||70|51954|A^4602:Glory of the Icecrown Raider (10 player)^^^^^^
73313|39046|Crimson Deathcharger|g|100|||20|52200|Q^Mograine's Reunion^D631^^^^^9
74856|40165|Blazing Hippogryph|f|0|||60|54069|T^^^^^^^15
74918|40191|Wooly White Rhino|g|0|||40|54068|T^^^^^^^15
75596|40533|Frosty Flying Carpet|f|280|||70|54797|C^Tailoring^^^425^^^25
75614|40625|Celestial Steed|b|0|||20|54811|T^^^^^^^18
75973|40725|X-53 Touring Rocket|b|0|||60|54860|T^^^^^^^17
]==]
