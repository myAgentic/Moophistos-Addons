-- What there is to learn about Ebonhold, for Moo School (School.lua). Each lesson is short enough for a small card. They're in the order in which one reads them when one wants to know everything at once.
-- Checked with Ebonhold's own player guide and its addon (December 2026).
--
-- A lesson: { key, chapter, title, icon, text, more = what's good to know, too, wow = only for those who are new to the game itself, tool = the module that comes with it, see = { page, what of it, the words
-- on the button }, also = the same for a second button on the card }

local _, BN = ...

BN.CHAPTERS = { "Your run", "Getting around", "Getting stronger", "Gold and things", "Other players", "Level 80" }

BN.LESSONS = {
  -- Your run
  { "run", 1, "One run", "Achievement_Level_80", "You take your hero from level 1 to 80, and that's called a run. It goes on until you accept death. Then your hero is level 1 again, but the Soul Ashes of the run belong to your account and make all "
    .. "of your heroes stronger.", more = "So a death isn't the end of anything here. It's how you get stronger.", tool = "level", see = { "level", "way", "The way to 80" } },
  { "echo", 1, "Echoes", "Spell_Arcane_ArcanePotency", "Every new level brings a choice of three Echoes, and you keep one. An Echo is a power that stays until the run ends. At level 80 you'll have 79 of them, and many can be taken more than "
    .. "once.", more = "The color says how good one is: white, green, blue or purple.", tool = "tomes", see = { "tomes", nil, "Pick a build" }, also = { "myown", nil, "I pick them myself" } },
  { "cards", 1, "Reroll, banish, freeze", "INV_Misc_Dice_01", "None of the three is any good? Reroll brings three others, once per run at first. Banish throws an Echo out for the rest of the run, three times. Freeze keeps a card for your next choice.",
    more = "The skill tree has more of all three, and every new run fills them up again." },
  { "own", 1, "Make your own build", "INV_Scroll_08", "You don't have to follow a build of somebody else. Pick every Echo yourself, and each card tells you what I know about it: who takes it, what it goes with, and what it's good for. "
    .. "I write down what you take.", more = "In your next life I can pick your own build for you.", tool = "tomes", see = { "myown", nil, "Make my own" } },
  { "ashes", 1, "Soul Ashes", "inv_soulash", "Creatures, quests and contracts give you Soul Ashes. They're only safe once they're in your account: after an offering at a Spirit Healer, or when the run ends. Until then they belong to this run.",
    more = "Creatures that are gray to you give none.", tool = "purse" },
  { "healer", 1, "The Spirit Healer", "Spell_Holy_GuardianSpirit", "Talk to one while you're alive and make an offering. It sends the ashes and shards of your run to your account, together with your bonus, and you just keep playing. Do that before you try "
    .. "something dangerous.", more = "You have five offerings a week. The first one costs 5 silver, the others 5 gold.", see = { "level", "way", "Lead me to one" } },
  { "contract", 1, "Death contracts", "INV_Misc_Note_01", "A Spirit Healer has contracts, too: 50 creatures in a zone, or every boss of a dungeon. Each one raises your bonus, up to +400%, and your next offering pays it out.",
    more = "You carry one at a time. When you die, the contract and the bonus are gone.", tool = "level", see = { "level", "way", "The best contracts" } },
  { "death", 1, "When you die", "INV_Misc_Bone_HumanSkull_01", "There are three ways to go on. Come back, and pay a part of this run's ashes: a quarter the first time, more each time after that. Let another player bring you back, that's free once per run. Or "
    .. "accept death: the ashes go to your account, and you begin again at level 1.", more = "Every class has Soul Tether from level 1 on. That's how you bring others back." },
  { "tree", 1, "The skill tree", "Ability_Druid_TreeofLife", "The ashes in your account buy steps in the skill tree, for all of your heroes and for good. Look twice before you press Apply Changes: what's bought can't be given back.",
    more = "Only a prestige clears the tree, and that comes much later.", tool = "tree", see = { "ash", nil, "Open the tree" } },
  { "lock", 1, "Echoes that stay", "INV_Misc_Key_14", "One Echo may be locked. It stays when the run ends, and comes back with one stack. More places open with the ashes in your tree: the second at 1,000,000, the third at 2,000,000, six in all.",
    more = "By the Tomes locks the important ones of your build by itself.", see = { "echoes", "mine", "My Echoes" } },
  { "spec", 1, "Your path at level 10", "Ability_Marksmanship", "At level 10 the three Echoes stand for the three talent trees of your class. The one that you take is your path for this run: every ten levels you choose one of three strong Echoes that belong to it.",
    more = "Your talents don't change with it. After a death you choose again." },

  -- Getting around
  { "stone", 2, "Waystones", "INV_Misc_Rune_01", "Those are the golden runes on the ground, in towns and at the doors of dungeons. Walk onto one, and it's open for all of your heroes. From then on you can travel there: open the world map and click it.",
    more = "There are no flight masters here. The waystones of the big cities are open from the start." },
  { "board", 2, "The Hero's Call Board", "INV_Misc_Note_02", "There's one in every starting area, and more in towns. Its contracts ask for creatures, dungeons, raids or things that you craft, and pay ashes, gold and more. When one is done, go back to a board for "
    .. "your reward.", more = "Most of them come back every day, the big ones every week.", tool = "routes", see = { "routes", nil, "Moo's Routes" } },
  { "finder", 2, "The dungeon finder", "INV_Misc_Map_01", "From level 15 on it finds you a group for a random dungeon, or sends you in alone. On top of the loot every run brings Orbs of Lost Memories.",
    more = "When a dungeon doesn't suit you, you can leave and queue again. Only at level 80 that has its price." },
  { "dungeon", 2, "Shapes on the floor", "Spell_Nature_Earthquake", "Bosses show an attack before it hits: circles, cones and lanes on the floor. Get out of the shape before it goes off, and nothing happens to you.",
    more = "The color says what kind of damage it is. What stays on the floor after it keeps hurting.", tool = "meter", see = { "meter", nil, "Moo's Meter" } },
  { "torment", 2, "Torment", "Spell_Fire_Incinerate", "That's how hard your world is. More Torment means stronger creatures, and more ashes, gold, experience and better loot. The open world goes up to Torment X, dungeons and raids go far beyond that.",
    more = "It opens as soon as one of your heroes is level 80. You change it in an inn or a city, up to level 10 anywhere." },
  { "portal", 2, "Demonic Portals", "Spell_Arcane_PortalUnderCity", "They stand out in the world. Give half of your life to open one, stay close, and survive the horde that comes out. Everybody who survives gets a cache.",
    more = "On a Torment there are Soul Ashes and Soul Shards in it, too.", tool = "portal", see = { "portal", nil, "Moo's Portals" } },

  -- Getting stronger
  { "talent", 3, "Talents", "Ability_Marksmanship", "From level 10 on each level gives you a talent point. Put most of them into one of the three trees. That one also decides which role your Echoes are for.",
    more = "By the Tomes shows where your build wants them.", wow = true },
  { "tome", 3, "Tomes of Echo", "INV_Misc_Book_09", "Some Echoes are sealed in tomes. Right-click a tome to learn it, and from your next run on its Echo can come up in your choices. Each boss has one of its own, and caches from the call board can hold some, "
    .. "too.", more = "Other players sell them at the auction house.", tool = "tomes", see = { "tomes", nil, "By the Tomes" } },
  { "orb", 3, "Orbs of Lost Memories", "inv_112_arcane_orb", "One orb takes a stack of an Echo away and gives you a new choice of three for it. Or save them up: 250 turn a white Echo green, and 500 turn a green one blue.",
    more = "The dungeon finder pays them. At level 80 the first run of the day brings ten times as many.", see = { "echoes", "mine", "My Echoes" } },
  { "affix", 3, "Affixes", "Trade_Engraving", "Some gear has an affix, an extra power for as long as you wear it. To keep one for good, take the piece apart at the Enchanted Anvil in Dalaran. The piece is gone then, but all of your heroes know the affix and can put it on "
    .. "other gear.", more = "They go from rank I to V, and V is what counts. One for another class does nothing for you.", see = { "anvil", nil, "The affix forge" } },
  { "medal", 3, "Achievements pay", "Achievement_Quests_Completed_08", "Many achievements make every Soul Ash worth more, for good and for all of your heroes. Some of them are quickly done.", tool = "medals", see = { "medals", nil, "Moo's Medals" } },
  { "mount", 3, "Riding", "Ability_Mount_RidingHorse", "What you've learned about riding counts for your whole account. Buy it once, and all of your heroes have it. The same goes for Cold Weather Flying.", tool = "stable",
    see = { "stable", "mounts", "Moo's Stable" } },

  -- Gold and things
  { "vendor", 4, "Vendors", "INV_Misc_Coin_02", "They buy nearly everything that you don't need. Sold or thrown away the wrong thing? The question mark in the game's menu bar has Item Recovery, with your last 100 things." },
  { "house", 4, "The auction house", "INV_Misc_Coin_17", "Here you buy from other players, and sell to them. The house keeps 15% of the price of everything that's sold.",
    more = "Moophisto's Tradesman Panel says what each thing brings, and puts it up with one click.", wow = true, tool = "panel" },
  { "mail", 4, "Your mailbox", "INV_Letter_15", "What you've bought and sold at the auction house comes by mail. You can also send things and gold to your other heroes and to friends.", wow = true, tool = "panel" },
  { "bank", 4, "Banks", "INV_Misc_Bag_10", "Besides your own bank there's a Warband Bank for all of your heroes together. It's unlocked once, for 1,000 gold, and it takes gold, too.",
    more = "What can't be sent by mail can't go in there.", tool = "panel" },
  { "job", 4, "Professions", "Trade_BlackSmithing", "You learn them from trainers in towns. What you make is worth gold, and the call board has contracts for it. Each of those also pays an Artisan Soul, and these buy a part of the skill tree of their own.",
    more = "The steps Jack of All Trades in the skill tree let you learn more professions at the same time.", tool = "crafts", see = { "path", nil, "Step by step" } },
  { "belt", 4, "Tools from the shop", "INV_Misc_Wrench_01", "Ebonhold's shop has tools like a mailbox, a bank or a vendor that open anywhere. They're in your Toolbelt. Nobody needs them to play well.",
    more = "The shop takes Donation Points. Some players sell those for gold.", tool = "belt", see = { "belt", nil, "The Toolbelt" } },
  { "trade", 4, "Trading with players", "INV_Misc_Coin_01", "Look at the trade window once more before you accept, because what's gone is gone. When somebody takes your things and doesn't do his part, write a ticket to the GMs.",
    more = "The exact price for things from Ebonhold's shop has to be said in the world or trade chat first. That's a rule here." },

  -- Other players
  { "world", 5, "World chat", "Ability_Warrior_BattleShout", "That's one channel for all players. Ask there when you're stuck, somebody nearly always knows. The server's rules want English in it.", tool = "chat", see = { "chat", nil, "Moo Chat" } },
  { "whisper", 5, "Whispers", "INV_Misc_Note_02", "Somebody has written to you, and only you can read it. Click the name to answer.", more = "Moo Chat keeps each talk in a tab of its own.", wow = true, tool = "chat", see = { "chat", nil, "Moo Chat" } },
  { "group", 5, "Playing together", "Spell_Holy_PrayerofSpirit", "Normal and each Torment are worlds of their own, so you only meet players who are on the same one. In a group only the leader can change it, and it changes for everybody.",
    more = "To stay on the same level as a friend, right-click your own picture and switch the experience bonuses off." },
  { "guild", 5, "Guilds", "INV_Shirt_GuildTabard_01", "A guild is the quickest way to get help, a group, and answers. Open it with the key J.", wow = true, see = { "friends", "guild", "Friends and guild" } },

  -- Level 80
  { "top", 6, "Level 80", "Achievement_Level_80", "Now the second half begins. Ebonhold has quests for it, the level 80 journey, and every step pays gold and orbs. Your first goal is Torment I: kill any raid boss, or clear ten dungeons of Northrend on Normal.",
    more = "Each Torment up to X opens the same way, one after the other. X opens all that come after it.", tool = "level", see = { "level", "after", "What to do now" } },
  { "raid", 6, "Raids", "INV_Misc_Head_Dragon_01", "You can go into any raid with any group, also when some bosses are dead already. Each boss has loot for you once a week, until Tuesday, whatever the Torment.",
    more = "After that you can still help the others.", tool = "raids", see = { "raids", nil, "Raid Lockouts" } },
  { "hour", 6, "Ten dungeons an hour", "INV_Misc_PocketWatch_01", "At level 80 all of your heroes together can do ten dungeons an hour. One counts as soon as its first boss is dead.",
    more = "The timer on your screen says when the next one is free.", tool = "casino" },
  { "shard", 6, "Soul Shards", "inv_10_jewelcrafting3_soulcage_frost", "You get them when every boss of a dungeon or a raid is dead. They buy steps of the skill tree that ashes can't, and a prestige turns them into Soul Essence.", see = { "ash", "soul", "What they buy" } },
  { "prestige", 6, "Prestige", "inv_misc_supersoulash", "A prestige clears your skill tree and takes all Soul Ashes of your account. In return your shards become Soul Essence. That buys a branch of its own, and nothing ever takes it away again.",
    more = "Your level, your run, your gear and your Echoes stay. There's no hurry, shards wait for you.", see = { "prestige", nil, "What it would bring" } },
  { "endless", 6, "The Endless steps", "Spell_Nature_TimeStop", "They're in the middle of the skill tree, and they never end. They open when your account has earned 215,000,000 Soul Ashes in all, and a prestige leaves them alone.", see = { "ash", "endless", "Show them" } },
  { "arena", 6, "The Argent Tournament", "Ability_Dualwield", "In the north of Icecrown: duels, titles and two Trials. In one you do as much damage as you can in three minutes. In the other up to five of you hold out against endless waves. Nobody really dies in there." },
  { "siege", 6, "Wintergrasp", "INV_Misc_Bomb_05", "Dying in the siege costs nothing. When you win it and the Reaper falls at its end, your contract bonus stays with you for two hours, even when you die. Mages in Dalaran and in every large city sign you up.", see = { "siege", nil, "When is it?" } },
  { "week", 6, "Every Tuesday", "INV_Misc_PocketWatch_02", "Each week begins anew: loot from every raid boss, your offerings, the big contracts on the call board, and the seven world bosses. The first dungeon finder run of a week brings a box with gear." },
}

for index, one in ipairs(BN.LESSONS) do
  one.key, one.chapter, one.title, one.icon, one.text, one.index = one[1], one[2], one[3], "Interface\\Icons\\" .. one[4], one[5], index
end
