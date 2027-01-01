-- Moo's Goals: "What do you want to do today?" For each goal it has the three best ways to get there right now, with your own numbers, and a button that begins it. Which way is the first one: what has paid you the
-- most so far, see Takings.lua, and until that's known what experienced players say, see Summit.lua. PageToday.lua shows it.

local _, BN = ...

local Checkup, Mint, Summit, Takings = BN.Checkup, BN.Mint, BN.Summit, BN.Takings
local max = math.max
local sort = table.sort

local TOP = 80
local DEEP = 27                         -- from about this Torment on dungeons and raids pay more shards than portals, that's Redox's experience
local RAIDS = 30                        -- and from this one on somebody can clear a raid by himself, so before that its loot of the week is better kept, says he
local LATEST = 1798970400               -- January 3, 2027: the Frostveil event is over by then

local Today = {}

BN.Today = Today

local function Page(name, more)
  return function() BN.OpenPage(name, more) end
end

local function Panel(name)
  return function()
    if not BN.OpenPanel(name) then
      BN.OpenPage("panel")
    end
  end
end

local function Torment()
  return BN.Setups.Torment()
end

-- The ways that several goals share: { title, words, button, takings = what its numbers are kept under }

local function Dungeons()
  local count, most, wait = BN.Hour.Clock()
  local words

  if not count then
    words = "The dungeon finder brings Orbs of Lost Memories on top, for every run."
  elseif wait then
    words = BN.Speak("All %d of this hour are done. The next one is free in %s.", most, BN.Clock(wait))
  else
    words = BN.Speak("%d of %d are left this hour, for all of your characters together.", max(0, most - count), most)
  end

  return { key = "dungeon", title = "Dungeons", words = words, button = { "To the dungeons", BN.Hour.Go, "Opens the dungeon finder. It's on the Torment that you're on." } }
end

local function Raids(words)
  local looted = Summit.Raids()

  -- the same that "After level 80" says
  if not words and Torment() < RAIDS then
    words = "Each boss has loot once a week. Redox: keep them for Torment XXX."
  end

  return { key = "raid", title = "Raids", words = words or looted == 0 and "Each boss has loot for you once a week, and you haven't looted any yet." or BN.Speak("Each boss has loot for you once a week. You've looted %d.", looted), button = {
    "Raid Lockouts", Page("raids"), "What each of your characters has looted this week." } }
end

local function Portals(words)
  return { key = "portal", title = "Demonic Portals", words = words, button = { "To the portals", function()
    if UnitLevel("player") >= TOP then
      Summit.ToPortals()
    else
      BN.OpenPage("portal")
    end
  end, "Moophisto leads you from one to the next. At level 80 he begins in Loch Modan." } }
end

local function Board(words)
  return { key = "board", title = "The call board", words = words, button = { "Moo's Routes", Page("routes"), "All contracts of a zone, one after the other." } }
end

-- What makes all of it worth more, for good: the achievement that you're closest to
local function Medal()
  -- the first one is the closest
  for _, one in ipairs(Summit.Bonuses()) do
    if not one.done and one.have and one.need and one.gain > 0 then
      return { words = BN.Speak("For good: \"%s\" makes every ash worth %d%% more. You have %s of %s.", one.name, one.gain, BN.Number(one.have), BN.Number(one.need)), button = { "Moo's Medals", Page("medals") } }
    end
  end

  return { words = "For good: many achievements make every ash worth more.", button = { "Moo's Medals", Page("medals") } }
end

local function Harvest()
  local one = Summit.Harvest()

  -- as long as nobody can buy it there's nothing to say about it
  if one and one.locked and one.rank == 0 then
    return nil
  end

  return { words = one and not one.full and not one.locked and BN.Speak("For good: Endless Harvest, you have rank %d. Every tenth rank doubles what it gives.", one.rank) or
    "For good: Endless Harvest in the middle of the skill tree. Every tenth rank doubles what it gives.", button = { "To the tree", Page("ash", "endless") } }
end

-- What a goal says while it's pinned to the screen: what comes next in a few words, how it stands, and how much of it is done.
local PINS = {
  level = function()
    local level = UnitLevel("player")

    return nil, BN.Speak("%s to go", BN.Tongue(BN.Plural(TOP - level, "level"))), level / TOP
  end,
  essence = function()
    local next, _, shards = Mint.Next(), Mint.Have()

    if next.ashes > 0 then
      return "ashes", BN.Speak("%s to go", BN.Number(next.ashes))
    elseif next.limit and next.room > 0 then
      return "shards", BN.Speak("%s of %s", BN.Number(shards), BN.Number(next.limit)), shards / next.limit
    end

    return "prestige", BN.Speak("It would bring %s right now", BN.Number(next.essence))
  end,
  gear = function()
    for _, one in ipairs((Checkup.Look())) do
      if one.state == "todo" and (one.key == "enchants" or one.key == "sockets" or one.key == "affixes" or one.key == "gear") then
        return one.title, one.words
      end
    end

    return nil, "Nothing is missing on what you wear"
  end,
  build = function()
    local build = BN.Build()
    local progress = build and BN.Echoes.Progress(build)

    return nil, progress and BN.Speak("%d of %d Echoes", progress.have, progress.want) or "You don't follow one yet", progress and progress.want > 0 and progress.have / progress.want or nil
  end,
}

-- The best way of all, and what it has paid so far, for the goals that nobody ever finishes
local function Best(goal)
  local way = Today.Ways(goal)[1]

  return way and way.title, way and way.rate or goal.status()
end

PINS.ash, PINS.shard = Best, Best

-- The goals. { key, title, icon, one sentence, status() = the second line in the list, ways() = the three ways, or fewer, more() = what helps for good, what = what's measured for it, steps = they come one
-- after the other instead, from, to = only for these levels }
Today.GOALS = {
  { "level", "Reach level 80", "Achievement_Level_80", "The quickest way up, and the more bonus you have on it, the more ashes you take along.", to = TOP - 1, status = function() return BN.Speak("You're level %d", UnitLevel("player")) end, ways = function()
    return { { key = "way", title = "Death contracts", words = BN.Speak("Each one raises your bonus, up to +400%%, and your next offering pays it out. You have +%d%% now.", BN.Healer.Bonus()), button = { "The way to 80",
      Page("level", "way"), "Moovelong leads you from level 1 to 80, contract by contract." } }, UnitLevel("player") >= 15 and Dungeons() or nil, Board("Contracts of your zone: creatures, dungeons, things to bring. They pay gold, too.") }
  end },
  { "ash", "Soul Ashes", "inv_soulash", "They buy the skill tree, for all of your characters and for good.", what = "ash", status = function()
    return BN.Speak("%s in this life", BN.Number(tonumber(BN.Run().soulPoints) or 0))
  end, ways = function()
    return { Dungeons(), Board("Its contracts pay ashes, gold and more, and most of them come back every day."), Portals("Everybody who survives the horde gets a cache, and on a Torment there are ashes in it."), Raids() }
  end, more = Medal },
  { "shard", "Soul Shards", "inv_10_jewelcrafting3_soulcage_frost", "They buy what ashes can't, and a prestige turns them into Soul Essence.", what = "shard", status = function()
    return BN.Speak("%s in the bank", BN.Number(select(2, Mint.Have())))
  end, ways = function()
    local portals = Portals("On a Torment there are shards in every cache. As long as you're still growing nothing brings more of them, says Redox.")
    local dungeons, raids = Dungeons(), Raids(Torment() < RAIDS and "They pay when every boss is dead. Redox: keep them for Torment XXX." or "They pay when every boss is dead, the same as dungeons. From about Torment XXVII on both bring more than portals.")

    dungeons.words = dungeons.words == nil and "" or BN.Tongue("They pay when every boss is dead.") .. " " .. BN.Tongue(dungeons.words)

    return Torment() >= DEEP and { dungeons, raids, portals } or { portals, dungeons, raids }
  end, more = Harvest },
  { "essence", "Soul Essence", "inv_misc_supersoulash", "It comes from a prestige, and what you buy with it stays through every prestige.", from = TOP, steps = true, status = function()
    return BN.Speak("%s so far", BN.Tongue(BN.Plural(Mint.Done(), "prestige", "prestiges")))
  end, ways = function()
    local next = Mint.Next()
    local _, shards = Mint.Have()
    local prestige = { "The prestige", Page("prestige"), "What the next one takes and brings, and a table of all 75." }
    local plan = BN.Tree.Ready() and BN.Call(BN.Tree.MaxPlan, "soul")
    -- the tree is the next stop only when something in it can be paid
    local empty = plan and plan.steps and #plan.steps == 0
    local fill = empty and { "Best for ashes", function() Today.Pick("ash") end } or { "To the tree", Page("ash", "soul") }

    return { { title = "Bank enough ashes", done = next.ashes == 0, words = next.ashes == 0 and "There are enough for the next prestige, spent or not." or BN.Speak("%s are missing. An offering or the end of a run banks what you've collected.", BN.Number(next.ashes)), button = fill }, { title = "Save up shards", done = next.limit ~= nil and next.room == 0, words = next.limit and BN.Speak("You have %s. This time %s count at the most, and that limit is there until your 16th prestige.",
      BN.Number(shards), BN.Number(next.limit)) or BN.Speak("You have %s, and all of them count.", BN.Number(shards)), button = { "Best for shards", function() Today.Pick("shard") end } }, { title = "Prestige", words = next.essence == 0 and
      BN.Speak("You need %s shards for the first Soul Essence.", BN.Number(next.rate)) or BN.Speak("Right now it would bring %s Soul Essence. It takes all ashes and clears the tree, but not what essence has bought.", BN.Number(next.essence)),
      button = prestige } }
  end, more = Harvest },
  { "gold", "Gold", "INV_Misc_Coin_02", "What you loot, what you make, and what others want to have.", what = "gold", status = function() return BN.Money(GetMoney()) end, ways = function()
    local dungeons = Dungeons()

    dungeons.words = BN.Tongue("Loot and a vendor: that's most of it.") .. " " .. BN.Tongue(dungeons.words)

    return { { key = "sell", title = "Sell what you have", words = "Moophisto's Tradesman Panel says what each thing in your bags is worth, and posts it for you. Tomes and affixes of rank V bring the most.", button = { "Sell", Panel("sell") } },
      dungeons, { key = "portal", title = "Demonic Portals", words = "Humanoids carry about ten times the gold of all others. Pick the portals with many of them.", button = { "Those with humanoids", function()
        BN.opt.portalrich = true
        BN.OpenPage("portal")
      end } }, { key = "raid", title = "Raids", words = "Long, and full of things that a vendor pays for.", button = { "Raid Lockouts", Page("raids") } } }
  end, more = function() return { words = "Contracts for things that you craft pay gold, too.", button = { "Professions", Page("crafts") } } end },
  { "gear", "Better gear", "INV_Chest_Plate16", "First what's missing on the pieces that you wear, because that's quickly done.", from = 60, status = function()
    local gear = Checkup.Mine()

    return BN.Speak("Gear level %d", gear)
  end, ways = function()
    local todo

    for _, one in ipairs((Checkup.Look())) do
      if one.state == "todo" and (one.key == "enchants" or one.key == "sockets" or one.key == "affixes" or one.key == "gear") then
        todo = (todo and todo .. ", " or "") .. BN.Tongue(one.title) .. ": " .. BN.Tongue(one.words)
      end
    end

    return { { key = "now", title = "What you wear now", done = todo == nil, words = todo or "Enchants, gems and affixes are all there.", button = { "Am I ready?", function() Today.Turn("ready") end } }, Raids(), { key = "affix", title = "Affixes",
      words = "Those that your build wants and you don't know yet: where each one drops, and who sells it.", button = { "Where to get them", Page("anvil", "unknown") } } }
  end },
  { "build", "A stronger build", "INV_Misc_Book_09", "Echoes are the biggest part of your strength.", status = function()
    local build = BN.Build()

    if not build then
      return "You don't follow one yet"
    end

    local progress = BN.Echoes.Progress(build)

    return BN.Speak("%d of %d Echoes", progress.have, progress.want)
  end, ways = function()
    local build = BN.Build()

    if not build then
      return { { key = "pick", title = "Pick a build", words = "Those of other players, rated for pushing and for farming. Its Echoes are picked for you when you level up.", button = { "Show builds", Page("tomes", "others") } }, { key = "own",
        title = "Make your own", words = "You pick every Echo yourself, and each card tells you about itself.", button = { "Make my own", function() BN.MyOwn.Ask() end } } }
    end

    local progress, tomes, free = BN.Echoes.Progress(build), 0, BN.Echoes.Orbs()

    for _, wish in ipairs(progress.missing) do
      local echo = BN.Echoes.Echo(wish.g, build.class)

      tomes = tomes + (echo and echo.tome and not BN.Echoes.Unlocked(echo) and 1 or 0)
    end

    local plan = BN.Tree.Ready() and BN.Call(BN.Tree.MaxPlan, "soul")
    local steps = plan and plan.steps and #plan.steps or 0

    return { { key = "swap", title = "Swap Echoes with orbs", done = #progress.missing == 0, words = #progress.missing == 0 and "You have everything that your build wants." or BN.Speak(
      "%d of your build are missing, and you have %s. The dungeon finder pays orbs.", #progress.missing, BN.Tongue(BN.Plural(free, "orb"))), button = { "Swap", Page("tomes", "swap") } }, { key = "tree", title = "The skill tree",
      done = BN.Tree.Ready() and steps == 0, words = not BN.Tree.Ready() and "Open your skill tree once, so that I can read it." or steps == 0 and "Nothing that you can pay right now." or BN.Speak("%s you could buy right now.",
      BN.Tongue(BN.Plural(steps, "step"))), button = { "To the tree", Page("ash", "soul") } }, { key = "tome", title = "Tomes", done = tomes == 0, words = tomes == 0 and "You know all that your build needs." or BN.Speak(
      "%d that your build needs aren't learned yet. Moo's Farm says where each one drops.", tomes), button = { "Where they drop", Page("farm", tomes > 0 and "tomebuild" or nil) } } }
  end },
  { "job", "Professions", "Trade_BlackSmithing", "Each contract for something that you craft also pays an Artisan Soul.", status = function() return BN.Speak("%s so far", BN.Tongue(BN.Plural(BN.Purse.Amount("artisan") or 0, "Artisan Soul", "Artisan Souls"))) end, ways = function()
    return { { key = "path", title = "From 1 to 450, step by step", words = "Any profession, one thing at a time: which trainer, what to get and where, and how many to make.", button = { "Show me", Page("path") } }, { key = "quests", title = "Contracts for crafted things", words = "The call board asks for something new every day. Make it or buy it, and bring it to a board.", button = { "What they want", Panel("quests") } }, { key = "crafts",
      title = "What you can make", words = "All recipes of all your professions, one queue, and what's on cooldown on any of your characters.", button = { "Professions", Page("crafts") } }, { key = "nodes", title = "Herbs, ore and pools",
      words = "What's around you, and when the next one is due.", button = { "Show me", Page("nodes") } } }
  end },
  { "fun", "Something else", "INV_Misc_Dice_01", "Not everything has to be good for something.", status = function() return "Mounts, games and more" end, ways = function()
    local mounts, all = BN.Stable.Count("mounts")
    local list = { time() < LATEST and BN.HasPage("frost") and BN.Switch.On("frost") and { key = "frost", title = "Frostveil", words = "Gifts and Presents are hidden all over the world, and it's over on January 2.", button = { "Frostveil Finder",
      Page("frost") } } or nil }

    list[#list + 1] = { key = "mounts", title = "Mounts and companions", words = BN.Speak("You have %d of %d mounts. The list says where the others come from.", mounts, all), button = { "Moo's Stable", Page("stable", "mounts") } }
    list[#list + 1] = { key = "looks", title = "Moomog", words = "Try on whole sets, and look like you want.", button = { "Moomog", Page("moomog") } }
    list[#list + 1] = BN.Switch.On("casino") and { key = "casino", title = "The Cowsino", words = "Roulette, blackjack, craps, slots and poker for free cowpies, never for gold.", button = { "Moo in", Page("casino") } } or nil

    return list
  end },
}

local side                              -- "today", "ready", "after" or "prestige"
local picked                            -- the goal that shows

function Today.Side()
  return side or "today"
end

function Today.Turn(name)
  side = name
  BN.Changed()
end

-- those for your level
function Today.List()
  local list, level = {}, UnitLevel("player")

  for _, goal in ipairs(Today.GOALS) do
    list[#list + 1] = level >= (goal.from or 1) and level <= (goal.to or 255) and goal or nil
  end

  return list
end

-- The one that shows: what you've clicked, what you've picked the last time, or the first one
function Today.Goal()
  local list = Today.List()

  for _, name in ipairs({ picked or "", BN.me and BN.me.goal or "" }) do
    for _, goal in ipairs(list) do
      if goal[1] == name then
        return goal
      end
    end
  end

  return list[1]
end

function Today.Pick(name)
  picked, side = name, "today"
  BN.me.goal = name
  BN.Changed()
end

-- The three best ways to a goal: { title, words, button, done, rate, torment }, the best one first. And what helps for good, or nil.
function Today.Ways(goal)
  local list, order = {}, {}

  for index, way in pairs(goal.ways()) do
    local rate = goal.what and way.key and Takings.Best(way.key, goal.what)

    way.rate, way.torment = nil, nil

    if rate then
      way.rate, way.torment = Takings.Words(way.key, goal.what)
    end

    list[#list + 1] = way
    -- by what it has paid, and those that nobody has measured yet stay in their order behind them
    order[way] = { rate or 0, index }
  end

  sort(list, function(a, b)
    local x, y = order[a], order[b]

    if not goal.steps and x[1] ~= y[1] then
      return x[1] > y[1]
    end

    return x[2] < y[2]
  end)

  for index = #list, 4, -1 do
    list[index] = nil
  end

  return list, goal.more and goal.more() or nil
end

-- how many ways of a goal have been measured
function Today.Measured(goal)
  local count = 0

  for _, name in ipairs(goal.what and Takings.WAYS or {}) do
    count = count + (Takings.Best(name, goal.what) and 1 or 0)
  end

  return count
end

-- One goal can stay on the screen, on the sign next to Moophisto, as long as he doesn't lead you anywhere: a player's wish by way of the reviewers, like the goals that one pins in other games. It's
-- off until somebody ticks it.
function Today.CanPin(goal)
  return goal ~= nil and PINS[goal[1]] ~= nil
end

function Today.IsPinned(goal)
  return goal ~= nil and BN.me ~= nil and BN.me.pinned == goal[1]
end

function Today.PinIt(goal)
  BN.me.pinned = goal and goal[1] or nil

  if goal then
    BN.ShowPointer()                    -- that's where it shows
  end

  BN.Changed()
end

-- what the sign says then, or nil
function Today.Pinned()
  if not BN.me or not BN.me.pinned or not BN.Switch.On("goals") or UnitAffectingCombat("player") then
    return nil
  end

  for _, goal in ipairs(Today.List()) do
    if goal[1] == BN.me.pinned then
      local what, words, part = PINS[goal[1]](goal)

      return { title = what and BN.Speak("%s: %s", BN.Tongue(goal[2]), BN.Tongue(what)) or BN.Tongue(goal[2]), line = BN.Tongue(words or ""), bar = part, own = true, sign = "Head", pinned = true,
        click = function(which)
          if which == "RightButton" then
            Today.PinIt(nil)
            BN.Say("The goal isn't on your screen any more. Moo's Goals has a tick that brings it back.")
          else
            Today.Pick(goal[1])
            BN.OpenPage("goals", "today")
          end
        end }
    end
  end

  -- level 80 is there, so this one is done
  BN.me.pinned = nil

  return nil
end

for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
  BN.On(event, function()
    if BN.me and BN.me.pinned then
      BN.Changed()
    end
  end)
end
