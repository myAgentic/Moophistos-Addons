-- Am I ready? A look at the whole character, like a friend would do it: how far players with about your gear and your prestige have got, what those have who are farther, and a list of everything that you're still
-- missing, with a button for each. How far somebody has got is the highest Torment on which he has killed a boss. Players with this addon tell each other that, see Feats.lua and Setups.lua, and Data/Reach.lua has
-- bare numbers for the beginning. PageToday.lua shows all of it.

local _, BN = ...

local Echoes, Gear, Glyphs, Locks, Tree = BN.Echoes, BN.Gear, BN.Glyphs, BN.Locks, BN.Tree
local abs, ceil, floor, max, min = math.abs, math.ceil, math.floor, math.max, math.min
local format, sort = string.format, table.sort

local TOP = 80
local GEAR, PRESTIGE, EACH = 8, 1.5, 0.3 -- so many levels of gear are one step apart, and so many prestiges, with a bit more for everyone that you have
local FAR, MOST, LEAST = 1.8, 15, 4     -- nobody farther away than that is like you, the nearest ones count, and with fewer it doesn't say anything
local GOALS = { 1, 3, 5, 10, 15, 20, 30 } -- the next Torment to look at is one of these
local SOLID = 0.9                       -- of a build's Echoes: from there on it's complete
local WEAK = 25                         -- a piece that's so many levels below the others stands out
local WORN = 30                         -- percent of durability
local ROOM = 6                          -- free places in the bags
local SAVE = 50000                      -- ashes that aren't in the account yet, from there on it says so
local FRESH = 4                         -- seconds that a look is good for

local Checkup = {}

BN.Checkup = Checkup

local kept, keptAt = nil, -FRESH

local function Middle(list)
  sort(list)

  return #list > 0 and list[ceil(#list / 2)] or nil
end

-- What everybody has told: { gear, prestige, torment, raid, players, affixes }, your own class and all others
local function Everybody()
  local list = {}

  for _, one in ipairs(BN.Setups.Everybody()) do
    if one.char >= TOP and one.push and one.push.torment > 0 and one.by ~= BN.name then
      list[#list + 1] = { one.level, one.prestige, one.push.torment, one.push.raid and 1 or 0, one.push.players or 1, #one.build.affixes }
    end
  end

  -- the numbers that came with the addon, as long as there's not enough of the others
  for _, one in ipairs(#list < 60 and BN.REACH or {}) do
    list[#list + 1] = one
  end

  return list
end

-- What you have yourself: level of the gear, prestige, affixes
function Checkup.Mine()
  local affixes = 0

  for _ in pairs(BN.WornAffixes()) do
    affixes = affixes + 1
  end

  return Gear.Level(), BN.Mint.Done(), affixes
end

-- Players like you: { count, usual = the Torment that half of them have reached, best, raids = how many of them in a raid, raid = the Torment that half of those have reached there, mine = your own best one,
-- next = { torment, count, gear, prestige, affixes = what half of those have who've got that far } }, or nil below level 80, or when too few are known
function Checkup.Reach()
  if UnitLevel("player") < TOP then
    return nil
  end

  local gear, prestige = Checkup.Mine()
  local list, all = {}, Everybody()

  for _, one in ipairs(all) do
    local far = abs(one[1] - gear) / GEAR + abs(one[2] - prestige) / (PRESTIGE + EACH * prestige)

    if far <= FAR then
      list[#list + 1] = { one, far }
    end
  end

  sort(list, function(a, b) return a[2] < b[2] end)

  local mine = BN.Feats.Mine()
  local reach = { count = min(MOST, #list), best = 0, raids = 0, mine = mine and mine.torment or 0 }
  local torments, raids = {}, {}

  for index = 1, reach.count do
    local one = list[index][1]

    torments[index], reach.best = one[3], max(reach.best, one[3])

    if one[4] == 1 then
      raids[#raids + 1], reach.raids = one[3], reach.raids + 1
    end
  end

  if reach.count < LEAST then
    reach.usual = nil
  else
    reach.usual, reach.raid = Middle(torments), #raids >= 3 and Middle(raids) or nil
  end

  for _, torment in ipairs(GOALS) do
    if torment > max(reach.usual or 0, reach.mine) and not reach.next then
      local gears, prestiges, affixes = {}, {}, {}

      for _, one in ipairs(all) do
        -- those who are much farther have much more than it takes
        if one[3] >= torment and one[3] <= torment * 1.6 + 1 then
          gears[#gears + 1], prestiges[#prestiges + 1], affixes[#affixes + 1] = one[1], one[2], one[6]
        end
      end

      if #gears >= LEAST then
        reach.next = { torment = torment, count = #gears, gear = Middle(gears), prestige = Middle(prestiges), affixes = Middle(affixes) }
      end
    end
  end

  return reach
end

-- What there is to look at. Each one gives nil when it doesn't count for you, or: good = there's nothing to do, words, button = { words, run }

-- the build that you follow, or one of your role, so that enchants and sockets can be looked at without one, too
local function Wanted()
  local build = BN.Build()

  if build and build.class == BN.class then
    return build, true
  end

  local role = BN.MyOwn.Role() or "melee"
  local top = Gear.Top(BN.class, { role = role, stats = {} })

  return { name = "", class = BN.class, goal = "farm", role = role, echoes = {}, never = {}, affixes = {}, stats = top and top.order or {}, spots = {} }, false
end

local function Tomes(tab)
  return function()
    BN.OpenPage("tomes", "mine")
    BN.TomesTab(tab)
  end
end

-- how many pieces miss an enchant, sockets are empty, affixes could go on right away, affixes there are, and the weakest piece
local function Pieces(build)
  local bare, holes, ready, weak = 0, 0, 0, nil
  local level = Gear.Level()

  for _, one in ipairs((BN.Call(Gear.All, build)) or {}) do
    for _, todo in ipairs(one.todo) do
      bare = bare + (todo == "no enchant" and 1 or 0)
      ready = ready + (todo == "affix learned" and 1 or 0)
    end

    if one.worn then
      holes = holes + (one.worn.empty or 0)

      if one.worn.level > 0 and level - one.worn.level >= WEAK and (not weak or one.worn.level < weak.level) then
        weak = { level = one.worn.level, name = one.worn.name, place = Gear.PlaceName(one.slot) }
      end
    end
  end

  return bare, holes, ready, weak
end

local ITEMS = {
  { "echoes", "Echoes", function(now)
    local _, all = Echoes.Mine()

    if not now.follows then
      return false, all == 0 and "You don't follow a build" or BN.Speak("%s, but no build", BN.Tongue(BN.Plural(all, "Echo", "Echoes"))), { "Pick a build", function() BN.OpenPage("tomes", "others") end }
    end

    local progress = Echoes.Progress(now.build)
    local part = progress.want > 0 and progress.have / progress.want or 1

    return part >= SOLID, BN.Speak("%d of %d that your build wants", progress.have, progress.want), Echoes.Orbs() > 0 and #progress.missing > 0 and { "Swap some", function() BN.OpenPage("tomes", "swap") end } or { "Show me", Tomes("echoes") }
  end, "The Echoes are the biggest part of your strength. What your build still misses comes with orbs: forget one that isn't in it, and choose again." },
  { "gear", "Gear", function(now)
    local level = Gear.Level()

    if now.weak then
      return false, BN.Speak("%s is weak: %d, not %d", BN.Tongue(now.weak.place), now.weak.level, level), { "Show me", Tomes("gear") }
    end

    -- as long as the game hasn't said what you wear there's nothing to judge
    if level == 0 then
      return nil, "not known yet"
    elseif now.next and now.next.gear - level >= GEAR then
      return false, BN.Speak("Too low for Torment %s", MooLadder.Roman(now.next.torment)), { "Show me", Tomes("gear") }
    end

    return true, BN.Speak("Level %d, no weak piece", level), { "Show me", Tomes("gear") }
  end, "The middle of everything that you wear. One old piece among good ones is the quickest thing to make better." },
  { "enchants", "Enchants", function(now)
    return now.bare == 0, now.bare == 0 and "All there" or BN.Tongue(BN.Plural(now.bare, "piece without one", "pieces without one")), { "Show me", Tomes("gear") }
  end, "Only places where most players have one count." },
  { "sockets", "Gems", function(now)
    return now.holes == 0, now.holes == 0 and "No socket is empty" or BN.Tongue(BN.Plural(now.holes, "empty socket")), { "Show me", Tomes("gear") }
  end, "An empty socket is a gift that nobody has opened." },
  { "affixes", "Affixes", function(now)
    if now.ready > 0 then
      return false, BN.Speak("%d more that you know could go on", now.ready), { "Put them on", Tomes("affixes") }
    elseif now.follows and now.next and now.affixes < now.next.affixes then
      return false, BN.Speak("%d on your gear, farther up it's %d", now.affixes, now.next.affixes), { "Where to get", function() BN.OpenPage("anvil", "all") end }
    end

    return now.affixes > 0, now.affixes > 0 and BN.Speak("%d on your gear", now.affixes) or "None on your gear yet", { "Show me", function() BN.OpenPage("anvil", "all") end }
  end, "Each piece can carry one, and a two-handed weapon counts it twice. Learn them at an Enchanted Anvil, then put them on your own gear. \"Farther up\" is what half of those have who are on the next Torment." },
  { "talents", "Talents", function()
    local free = GetUnspentTalentPoints and tonumber((GetUnspentTalentPoints())) or 0

    return free == 0, free == 0 and "All spent" or BN.Tongue(BN.Plural(free, "point to spend", "points to spend")), { "Show me", Tomes("talents") }
  end, "Points that lie around don't help anybody." },
  { "glyphs", "Glyphs", function(now)
    local list, count = Glyphs.Mine() or {}, 0

    for place = 1, 6 do
      count = count + ((list[place] or 0) > 0 and 1 or 0)
    end

    return count >= 6, count >= 6 and "All six" or BN.Speak("%d of 6", count), { "Show me", Tomes("glyphs") }
  end, "Three big ones and three small ones. The tab says what others of your class have in them." },
  { "tree", "Skill tree", function()
    if not Tree.Ready() then
      return nil, "Open it once, so I can read it", { "Open it", function() BN.OpenPage("ash") end }
    end

    local plan = BN.Call(Tree.MaxPlan, "soul")
    local count = plan and plan.steps and #plan.steps or 0

    return count == 0, count == 0 and "Nothing to buy right now" or BN.Speak("%s you could buy now", BN.Tongue(BN.Plural(count, "step"))), { "Open it", function() BN.OpenPage("ash", "soul") end }
  end, "What you buy there counts for all of your characters, and nobody takes it away before a prestige." },
  { "locks", "Locked Echoes", function()
    local count, places = Locks.State()

    if places == 0 then
      return nil
    end

    return count >= places, BN.Speak("%d of %d places used", count, places), { "My Echoes", function() BN.OpenPage("echoes", "mine") end }
  end, "A locked Echo comes with you into the next life." },
  { "bank", "Your ashes", function()
    local left = BN.Healer.Offerings()
    -- what this life has brought, and nobody has paid out yet
    local ashes = tonumber(BN.Run().soulPoints) or 0

    if ashes < SAVE then
      return true, "Nothing worth an offering yet"
    end

    return left == 0, BN.Speak("%s aren't safe yet", BN.Number(ashes)), left > 0 and { "Show me", function() BN.OpenPage("level", "way") end } or nil
  end, "They're safe after an offering at a Spirit Healer. There are five a week, and your contract bonus is paid out with it. When you accept death they go to your account, too." },
  { "repair", "Durability", function(now)
    return now.worn >= WORN, BN.Speak("The most worn piece: %d%%", now.worn)
  end, "A piece at 0% does nothing any more. Any vendor with an anvil repairs it, and the vendor of your Toolbelt does, too." },
  { "bags", "Bags", function(now)
    return now.room >= ROOM, BN.Speak("%s free", BN.Tongue(BN.Plural(now.room, "place")))
  end, "A dungeon brings a lot. What's full can't take any loot." },
}

local function Worn()
  local least = 100

  for slot = 1, 18 do
    local now, all = GetInventoryItemDurability(slot)

    if now and all and all > 0 then
      least = min(least, floor(100 * now / all + 0.5))
    end
  end

  return least
end

local function Room()
  local free = 0

  for bag = 0, 4 do
    local count, family = GetContainerNumFreeSlots(bag)

    free = free + ((family or 0) == 0 and count or 0)
  end

  return free
end

-- All of it: { { key, title, state = "good", "todo" or "unknown", words, button, tip }, ... }, how many are good, how many there are, and the reach
function Checkup.Look(fresh)
  if kept and not fresh and GetTime() - keptAt < FRESH then
    return kept.list, kept.good, kept.of, kept.reach
  end

  local now = {}

  now.build, now.follows = Wanted()
  now.reach = Checkup.Reach()
  now.next = now.reach and now.reach.next
  now.bare, now.holes, now.ready, now.weak = Pieces(now.build)
  now.affixes = select(3, Checkup.Mine())
  now.worn, now.room = Worn(), Room()

  local list, count, of = {}, 0, 0

  for _, item in ipairs(ITEMS) do
    local good, words, button = item[3](now)

    if words then
      list[#list + 1] = { key = item[1], title = item[2], state = good == nil and "unknown" or good and "good" or "todo", words = words, button = button, tip = item[4] }
      count, of = count + (good and 1 or 0), of + (good ~= nil and 1 or 0)
    end
  end

  -- What there is to do comes first: what's quickly done and free, then the rest in the order that it helps. A broken piece counts for nothing, points that lie around cost nothing, and so on.
  local order = {}
  local quick = { repair = 1, talents = 2, tree = 3, affixes = now.ready > 0 and 4 or nil, echoes = now.follows and Echoes.Orbs() > 0 and 5 or nil }

  for index, one in ipairs(list) do
    order[one] = one.state == "good" and 200 + index or one.state == "todo" and quick[one.key] or 100 + index
  end

  sort(list, function(a, b) return order[a] < order[b] end)
  kept, keptAt = { list = list, good = count, of = of, reach = now.reach }, GetTime()

  return list, count, of, now.reach
end

function Checkup.Forget()
  kept = nil
end

-- the first of the goals that's above so many
local function After(torment)
  for _, goal in ipairs(GOALS) do
    if goal > torment then
      return goal
    end
  end
end

-- What it comes down to: a title, a few words, and more of them for the tooltip
function Checkup.Verdict(reach)
  local gear, prestige = Checkup.Mine()

  if UnitLevel("player") < TOP then
    return "You're on your way to 80", "At level 80 I compare you with other players and say which Torment you're ready for. Until then the list at the left is what makes you stronger."
  elseif not reach or not reach.usual then
    -- that's not an answer, so what's next stands large
    local next = reach and (reach.next and reach.next.torment or After(reach.mine))

    return next and BN.Speak("Next: Torment %s", MooLadder.Roman(next)) or "I don't know enough players like you yet", next and "I don't know enough players like you yet." or "", BN.Speak("Your gear is level %d, and you've had %s. As soon as others with about the same tell me how far they've got, I can say what you're ready for.", gear, BN.Tongue(BN.Plural(prestige,
      "prestige", "prestiges")))
  end

  local own = reach.mine > 0 and BN.Speak("You've got to Torment %s so far.", MooLadder.Roman(reach.mine)) or BN.Tongue("You haven't killed a boss on a Torment yet, as far as I've seen.")
  local raid = reach.raid and "\n" .. BN.Speak("In raids: Torment %s, by %d of them.", MooLadder.Roman(reach.raid), reach.raids) or ""

  return BN.Speak(reach.mine >= reach.usual and "You're ahead of players like you" or "Ready for Torment %s", MooLadder.Roman(reach.usual)), BN.Speak(
    "That's how far half of the %d players got who have about your gear (level %d) and your prestige (%d). The best one of them got to Torment %s.", reach.count, gear, prestige, MooLadder.Roman(reach.best)) .. " " .. own .. raid
end

-- The way to the next one: { torment, count, { title, have, want }, ... }, or nil
function Checkup.Steps(reach)
  local next = reach and reach.next

  if not next then
    return nil
  end

  local gear, prestige, affixes = Checkup.Mine()

  return { torment = next.torment, count = next.count, { "Gear", gear, next.gear }, { "Prestige", prestige, next.prestige }, { "Affixes", affixes, next.affixes } }
end

for _, event in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_TALENT_UPDATE", "GLYPH_ADDED", "UPDATE_INVENTORY_DURABILITY" }) do
  BN.On(event, function(_, unit)
    if event ~= "UNIT_INVENTORY_CHANGED" or unit == "player" then
      kept = nil
    end
  end)
end
