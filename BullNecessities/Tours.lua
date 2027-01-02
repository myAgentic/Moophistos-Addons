-- What the walkthroughs teach, see Walk.lua. There's one for each page, and a long one for builds, because everything else hangs on those. The parts that they point at are named by the pages
-- themselves (page.parts), and those of the window are in Window.lua.

local _, BN = ...

local format = string.format

-- opens a tab of By the Tomes, with a build to look at: the one that shows, the one that you follow, or Moophisto's pick
local function Tab(name)
  return function() BN.TomesTab(name) end
end

-- opens one of the Toolbelt's tools
local function Tool(name)
  return function() BN.OpenPage("belt", name) end
end

-- opens one of the skill tree's maps. The one that the page opens with stays the same.
local function Ash(name)
  return function() BN.OpenPage("ash", name) end
end

-- opens one of the tabs of My Echoes. "some": what you have, or all of them as long as you have none, because then there's nothing to look at.
local function Mine(name)
  return function()
    BN.OpenPage("echoes", name ~= "some" and name or next((BN.Echoes.Mine())) and "mine" or "all")
  end
end

-- opens one of the tabs of Moo's Stable
local function Barn(name)
  return function() BN.OpenPage("stable", name) end
end

-- somebody has clicked another build, or the same one again
local function Clicked(_, before)
  before.looked = before.looked or { BN.TomesLooking() }

  return BN.TomesLooking() ~= before.looked[1]
end

local function Overview() return BN.opt.overview end
local function NoPurse() return not BN.opt.purse end
local function Single() return not BN.opt.overview end
local function Follows() return BN.Build() ~= nil end
local function Alone() return #BN.Folk.Friends() == 0 and #BN.Folk.Guild() == 0 end

-- somebody has to be there to look at
local function Somebody()
  if not BN.Parts("friends").player then
    BN.OpenPage("friends", #BN.Folk.Friends() > 0 and "friends" or "guild")
  end
end

-- MooUI isn't on the screen, so there's nothing to point at. And frames for what isn't there right now show an example as long as the walkthrough is about them.
local function NoMooUI() return not BN.MooUI.Built() end
local function Examples() BN.MooUI.Example(true) end

-- the list of objectives isn't on the screen, and when it's folded up it gets unfolded
local function NoList() return not (BN.QuestBar.Frame() and BN.QuestBar.Frame():IsVisible()) end
local function Unfold()
  if BN.opt.questfold then
    BN.opt.questfold = false
    BN.Changed()
  end
end
-- nothing that you have of your build could be better
local function NoGrades() return BN.TomesRises() == 0 end

-- the build doesn't miss an affix, so there's nothing to ask for
local function Whole() return BN.MissingAffixes()[1] == nil end

-- wears nothing that takes an affix
local function Bare()
  for _, place in ipairs(BN.Gear.PLACES) do
    if BN.Gear.Worn(place[1]) then
      return false
    end
  end

  return true
end

BN.TOURS = {
  { name = "around", title = "Take the tour", page = "routes", roams = true, steps = {
    { at = { "bar", "all" }, skip = Overview, title = "The small bar", text = "Each tab is a module. A click opens it in a window of its own, a second click closes it. A right-click on a tab gives it a star. Drag the bar wherever you like by its end. A right-click there has more: words or pictures, where it unfolds, or a bar with only your favorites." },
    { at = { "menu" }, skip = Single, title = "The menu", text = "Each line is a module. A dot says that something of it is on right now." },
    { at = { "purse" }, skip = NoPurse, title = "Ashes, shards, orbs and essence", text = "What you can spend right now. Drag it wherever you like, and click one to spend it. A right-click has more: upright, what this life has brought, or hide it." },
    { page = "school", at = { "box" }, title = "Moo School", text = "New to Ebonhold, or puzzled by something? Each part of the game in a few sentences. It can also explain things one by one, when you run into them." },
    { page = "goals", at = { "ways", "goals" }, start = function() BN.Today.Turn("today") end, title = "Moo's Goals", text = "Not sure what to do? Pick what you want, and see the three best ways to it, with your own numbers. It also says whether you're ready for the next Torment." },
    { page = "routes", at = { "go" }, title = "Moo's Routes", text = "Farms the call board of your zone. One click, and it takes the contracts, Moophisto leads you to the creatures, and what's done is turned in and taken again." },
    { page = "level", at = { "card" }, start = function() BN.Level.Turn(false) end, title = "Moovelong", text = "From level 1 to 80, one step at a time, with up to 400% more ashes at the end. There's always exactly one next thing to do, and it helps you with it." },
    { page = "tomes", at = { "list" }, start = function() BN.TomesSide("others") end, title = "By the Tomes", text = "Whole builds, the best ones first. Follow one, and it takes your Echoes for you, learns your talents, locks what counts for "
      .. "your next life, and shows which gear and affixes you still need." },
    { page = "web", at = { "canvas" }, title = "Moo's Web", text = "Every Echo of this life as a spider web, with the choices that you didn't take, and all of your past lives." },
    { page = "tree", at = { "page" }, title = "Skill tree", text = "It remembers the order in which you build your skill tree. After a prestige one click buys it back." },
    { page = "belt", at = { "tools" }, title = "Toolbelt", text = "What you own from Ebonhold's shop, all in one place: call board, mailbox, auction house, banks, vendor, auto loot, affixes. It also says what's never sold." },
    { page = "farm", at = { "list" }, title = "Moo's Farm", text = "Where to get cloth, ore, herbs, tomes and affixes, and how likely it is. Moophisto leads you there." },
    { page = "herdbook", at = { "list" }, title = "Moo's Herdbook", text = "Ebonhold's database in the game: look up Echoes, items, bosses, zones and creatures, and click from one to the next." },
    { page = "portal", at = { "list" }, title = "Moo's Portals", text = "The Demonic Portals that are open right now, and the way to them." },
    { page = "bossmods", at = { "spells" }, title = "Moo's Bossmods", text = "What every boss does and when, with bars and big words while you fight him. It measures Ebonhold's own times, so it gets better with every fight." },
    { page = "chat", at = { "talk" }, title = "Moo Chat", text = "Whispers, guild, group, world and trade in one window, with quick emotes at its side. It fixes your typos and can take the place of the game's own chat." },
    { page = "chat", at = { "others", "talk" }, title = "Three with a window of their own", text = "MooRanks for your guild's ranks. Professions with one queue for all of your characters. And Moophisto's Tradesman Panel: auction house, tomes, DP "
      .. "market, services, mail and Moo's Piggy Bank." },
    { page = "casino", at = { "tabs" }, title = "Cowsino", text = "Roulette, blackjack, craps, slots and poker for free cowpies, for the time in which no dungeon lets you in. It has nothing to do with gold." },
    { page = "stable", at = { "tabs" }, title = "Moo's Stable", text = "Your mounts and companions, and where the missing ones come from." },
    { page = "maker", at = { "rows" }, title = "Macro Maker", text = "Drag your skills in, say how they go together and give each one an \"if\". It writes the macro and puts it on your bar." },
    { page = "medals", at = { "top" }, title = "Moo's Medals", text = "Every achievement that makes your ashes permanently worth more, how far you are, and a small list of them for your screen." },
    { at = { "dots" }, title = "More pages", text = "Behind the three dots: friends and guild with everybody's build, Moomog for the looks of your gear, the affix forge, prestige, vendors and all banks as one bag. "
      .. "They also come up by themselves, in the place of the old windows." },
    { page = "settings", at = { "views" }, title = "Settings", text = "Which modules are on, whose windows open, what it does for you and what it tells you, and the pointer with the map. \"Wait for my click before each step\" is for those who want to decide everything themselves." },
    { page = "settings", at = { "all" }, title = "All in one window, or one for each", text = "This switches between the two at any time. The corner of a window makes everything in it bigger, and the tab under it makes its lists longer." },
    { page = "settings", at = { "walk" }, title = "That's all of them", text = "This button is on every window. It takes you through that module in all its details." },
  } },
  { name = "builds", title = "How builds work", page = "tomes", steps = {
    { at = { "box", "page" }, start = Tab("echoes"), title = "What a build is", text = "The whole plan for a character: Echoes in the order in which they count, talents, gear with enchants, gems and glyphs, affixes, stats and "
      .. "skills. You follow one, and from then on Echo picks, tooltips, the auction house and the pointer go by it." },
    { at = { "where" }, start = function() BN.TomesSide("others") end, title = "Where builds come from", text = "\"Yours\" are the ones that you've saved. \"Others\" has builds that players here tell each other, builds from "
      .. "Ebonhold's journal and its website, and those of the best players." },
    { at = { "whose" }, title = "Which class", text = "Your own class first. You can look at every other class, too, and save a build for an alt." },
    { at = { "list" }, title = "The list, best ones first", text = "\"Moophisto's pick\" is put together for your class from what works best and is easy to get. That's the one to begin with. \"Top Leaderboard Builds\" are the ten best "
      .. "players of the class. Then come all others." },
    { at = { "list" }, title = "What the four numbers mean", text = "Each one goes from 1 to 10. The skull is pushing: how high a Torment it takes. The ear of corn is farming: how fast it clears. The bull is the Moo rating of both, "
      .. "and pushing counts twice. The tome says how hard its Echoes are to get." },
    { at = { "sorting" }, title = "Sort them your way", text = "By the Moo rating, by pushing or farming alone, or by what's cheapest to get. Somebody new is better off with a build of 7 that costs little than with a 9 that he never "
      .. "gets together." },
    { at = { "list" }, title = "Click a build to look at it", done = Clicked, start = function() BN.TomesSide("others") end, text = "Nothing changes for your character by looking. At the right you see all of it." },
    { at = { "card" }, start = Tab("echoes"), title = "Whose it is, and how far you are", text = "The card says who made it. The bar says how much of it you have already, and the four numbers are here again: hold the mouse on them for the "
      .. "reasons, and for where its Echoes come from." },
    { at = { "follow" }, title = "Follow it", done = Follows, text = "That's the most important click. It puts the build into your own list, and from now on everything goes by it. You can switch to another one at any time." },
    { at = { "auto" }, title = "Echoes by themselves", text = "With this tick it takes the Echoes for you when you level up: the highest on the list first, at once. The chat says which one, and why. While something is still missing it rolls "
      .. "again, and it keeps some rerolls for later." },
    { at = { "picker" }, title = "Or with your own hand", text = "The Echo picker is a small window: it takes them for you, or only shows which card is best and why, on Ebonhold's own cards, too. It also says what's still missing, and hunts for it with as many orbs as you allow." },
    { at = { "tabs" }, start = Tab("echoes"), title = "The parts of a build", text = "Eight tabs, and I show you each of them now. In the list a tick means that you have all of it, a dot that you have some, and a ring that it's missing." },
    { at = { "echoes", "box" }, start = Tab("echoes"), title = "Echoes", text = "The order is the point: what stands at the top is taken first. The number says how many of it the build wants. Some only come from a tome that you have to learn "
      .. "before, and the build is only complete with those. What you've banished or forgotten in this life stands at the end, and a line at the top leads there." },
    { at = { "tomes", "box" }, start = Tab("echoes"), title = "Buy the missing tomes", text = "This opens the auction house with the tomes of this build that you don't know yet, the cheapest "
      .. "first. Moophisto's Tradesman Panel can also wait for one and buy it when it's cheap: that's \"Lasso Tome\"." },
    { at = { "box" }, start = Tab("talents"), title = "Talents", text = "The three trees, with what the build wants and what you have. One button puts your free points where they belong, and with the tick \"Learn talents for me\" that happens by "
      .. "itself when you level up." },
    { at = { "box" }, start = Tab("glyphs"), title = "Glyphs", text = "Three major and three minor ones, each with what it does. Click one in your own build to see every glyph of your class and pick another. The button next to it puts one in from your bags, or looks for it at the auction house. A build without any shows what others of your class and role really have in, and \"Take these\" puts those into yours." },
    { at = { "box" }, start = Tab("gear"), title = "Gear, place by place", text = "Click a place on the body. You see what the best players wear there, whether something better is in your bags, and which enchant, gems and affix go on it." },
    { at = { "box" }, start = Tab("affixes"), title = "Affixes", text = "Every line has the button for what comes next: \"Buy\" it, \"Learn\" it from a piece in your bags, or \"Enhance\" your item with it. Only rank V is offered. A click on "
      .. "the line shows where it drops." },
    { at = { "askAll" }, start = Tab("affixes"), skip = Whole, title = "Nobody sells it?", text = "Then ask. \"Ask for them\" writes a question for the world chat or your guild: who can engrave what you're missing on a BoE of yours? Say how much gold you pay, or leave that empty and they tell you "
      .. "a price." },
    { at = { "box" }, start = Tab("stats"), title = "Stats and armor", text = "What counts most stands first. The tooltips of items go by that, and so does the search for upgrades in your bags." },
    { at = { "box" }, start = Tab("skills"), title = "Skills", text = "What to press against one boss, and what against many enemies. It's what players with this build really use, or a guess from its talents and Echoes. It says which." },
    { at = { "tabs" }, start = Tab("echoes"), title = "Swap what doesn't fit", text = "The last tab has your Echoes that aren't in the build that you follow. Orbs of Lost Memories trade them for new choices, until the "
      .. "build is complete. No orb is ever spent without your Yes, and what's forgotten is gone for good." },
    { at = { "grades" }, start = Tab("echoes"), skip = NoGrades, title = "Upgrade Echoes", text = "White, green and blue are the same Echo, one better than the other. This shows what you have in a lower quality, and two ways up side by side: "
      .. "a draw that costs little and can lose the Echo, or 250 and 500 orbs, and it's certain. You see both prices and the risk, and it asks before an orb is spent. The arrows on the list lead there, too." },
    { at = { "edit", "card" }, start = Tab("echoes"), title = "Make it your own", text = "Edit changes everything: pull an Echo up or down with the mouse, click its number and type how many you want, and pick those that you never want, talents, affixes and stats. \"Copy\" keeps the old one next to it, "
      .. "for example one for bosses and one for farming." },
    { at = { "new", "now" }, start = function() BN.TomesSide("mine") end, title = "Or begin with what you have", text = "The button \"New build\" has all the ways. \"What I have\" makes a build out of your character: Echoes, talents, glyphs, gear and affixes." },
    { at = { "list" }, start = function() BN.TomesSide("mine") end, title = "Make your own build while you play", text = "The line \"Make your own build\" is for whoever wants to pick every Echo himself. Nothing is picked or rolled for "
      .. "you then. As soon as the three cards come up a window tells you about each one, and what you take is written down as your build." },
    { at = { "live", "import", "new" }, title = "Get one from somebody else", text = "\"Ask a player\" asks the addon of somebody who's online for everything that he plays. \"Paste a code\" takes codes of this addon and of Ebonhold's website." },
    { at = { "share", "card" }, start = Tab("echoes"), title = "Give yours to others", text = "Share makes a code that you can post anywhere, or puts the build into the list \"Others\" of everybody who has this addon." },
    { at = { "page" }, title = "What happens from now on", text = "Level up, and Echoes and talents come by themselves. Tooltips say what fits. The auction house shows what's missing. And at level 80 orbs swap what's left. You only have to look in here "
      .. "when you want something else." },
  } },
  { name = "routes", title = "Moo's Routes: the call board", page = "routes", steps = {
    { at = { "list" }, title = "The contracts of your zone", text = "What the call board has here, and how often you've done each of them. Take the tick out of what you don't like." },
    { at = { "pick", "ways" }, title = "Pick up local quests", text = "Everything of the zone where you are with one click, without a route. The arrow next to it does it by itself in every zone, or makes a macro for your action bar." },
    { at = { "go" }, title = "Start the route", text = "It takes them all, sorts them by the shortest way, and Moophisto leads you to the creatures themselves. What's done is turned in and taken again until the tally is full." },
    { at = { "zones" }, title = "The best zones", text = "Sorted by ashes, shards or caches. Click one to see its contracts. When your zone is empty the route goes on in the next one that's worth it." },
    { at = { "travel" }, title = "Get there", text = "The nearest waystone that you have for the zone that you look at." },
    { at = { "search" }, title = "Look for one", text = "By its name, by a creature or by a zone." },
    { at = { "week" }, title = "What the week brings", text = "Every five turn-ins are a cache, and every twenty an elixir. Hold the mouse on the bars." },
    { at = { "wheel" }, title = "Dungeons and raids", text = "The daily and weekly contracts for a dungeon or a raid are taken once you're inside it. What works once per account always asks first. The settings have a tick for each." },
  } },
  { name = "level", title = "Moovelong: level 1 to 80", page = "level", steps = {
    { at = { "way" }, start = function() BN.Level.Turn(false) end, title = "Your way to level 80", text = "\"Full bonus\" takes contracts from the Spirit Healer on the way, for up to +400% on the ashes that you offer at the end. \"Only fast\" is one dungeon after the other, without contracts." },
    { at = { "road" }, title = "The road", text = "What comes at which level. A tick is done, the dot is where you are now, and a click brings a step back that you've skipped." },
    { at = { "card" }, title = "The next thing to do", text = "There's always exactly one, and the pointer on your screen says the same. The large button helps with it: a teleport, the dungeon finder, or the healer." },
    { at = { "bonus" }, title = "Your contract bonus", text = "Every contract adds to it, up to 400%. Next to it are the ashes that you can offer. Dying loses the bonus, but Last Resort in the skill tree saves it, so get that one early." },
    { at = { "list" }, title = "The Spirit Healer's contracts", text = "\"comes next\" is always the one with the highest bonus. Click another one, and that one is next. When one is dangerous, a word at the right says why." },
    { at = { "extras" }, title = "Which dungeons count", text = "Dungeons of these places are only taken by themselves with the tick. Those in Outland hit hard for your level." },
    { at = { "go", "one" }, title = "Start it, and it goes by itself", text = "It takes the contract, joins the dungeon finder until it's the right one, turns in and teleports you to the next healer. Each step has a No, two seconds long. Fighting is up to you." },
    { at = { "now80" }, start = function() BN.Level.Turn(true) end, title = "After level 80", text = "The other side of this page is a guide by Redox. At the top it says what's worth doing right now, and the large button takes you there." },
    { at = { "goals" }, title = "The seven things that count", text = "From the Endless steps of the skill tree to more characters, each with how far you are. Click one." },
    { at = { "goal" }, title = "With your own numbers", text = "How many ashes, shards or ranks are missing, and where the creatures for the slayer achievements are. A click on one of those leads you there." },
  } },
  { name = "web", title = "Moo's Web: your past lives", page = "web", steps = {
    { at = { "canvas" }, title = "The web of this life", text = "Every Echo that you've taken is a knot, from level 2 in the middle to 80 at the rim. Zoom in with the wheel, and you also see the ones that you didn't take. Drag it to look around." },
    { at = { "views" }, title = "The skill tree of that life", text = "The second tab shows which steps of the skill tree you had." },
    { at = { "lives" }, title = "All your lives", text = "Each one is written down while you play: how far it came, and how it ended. Click one to see its web." },
    { at = { "asBuild", "lives" }, title = "Do it again", text = "Pick a life that went well: \"Save it as a build\" takes its Echoes. On the tab \"Skill tree\", \"Follow its skill tree\" takes the tree." },
  } },
  { name = "tree", title = "Skill tree: after a prestige", page = "tree", steps = {
    { at = { "list", "page" }, title = "Your steps, in their order", text = "Build your tree on the map in here or in Ebonhold's window. Every step is written down in the order in which you buy it. It belongs to your whole account." },
    { at = { "buy" }, title = "After a prestige: one click", text = "It buys the same steps again, as far as your ashes go. It asks before, because what's bought can't be taken back." },
    { at = { "auto", "buy" }, title = "Or by itself", text = "With the tick \"Buy the next steps for me\" they're bought whenever there are enough ashes, five seconds before with a No." },
    { at = { "ward" }, title = "Last Resort, and goals", text = "Last Resort saves your bonus when something would kill you. \"Goals\" are what you want next, up to six, picked by name. They come after your own steps." },
    { at = { "paths" }, title = "Several trees", text = "\"Save my tree\" keeps one, for example one for farming and one for pushing. A click shows it, \"Follow this tree\" makes it the one that's bought next." },
    { at = { "import" }, title = "Trees of others", text = "A code of this addon, or a link of the Skill Tree Builder on project-ebonhold.com." },
  } },
  { name = "ash", title = "Skill tree: pick and buy", page = "ash", steps = {
    { at = { "map" }, start = Ash("web"), title = "The tree that you know", text = "The same tree as in Ebonhold's own window, with the same clicks, and it opens in its place. The rims tell you what's what: a thick one is yours, a dashed one can be taken right now, and a thin one comes later. Drag the map, and zoom with the wheel." },
    { at = { "map" }, start = Ash("web"), title = "Click what you want", text = "It gets a second ring, and so does everything that's still missing in front of it. With Shift it's ten ranks, with Ctrl as many as you can pay, and a right-click takes it back. The numbers say in which order it's bought." },
    { at = { "pools", "apply" }, start = Ash("web"), title = "Then buy it", text = "At the left is what you have left. Nothing is bought before you click the button at the right, and it asks first, because that can never be taken back. What you can't pay yet waits." },
    { at = { "tabs" }, start = Ash("soul"), title = "The simple way", text = "The other tabs show whole branches. Ashes and shards, Soul Essence, and Artisan Souls: each has a map of its own and its own money, so nothing hides behind something else. The page remembers which way you like better." },
    { at = { "map" }, start = Ash("soul"), title = "Click the end of a branch", text = "The round pictures are the ends. One click picks everything that's still missing up to there, so you never have to look for a spot that you've missed. Click it again, and it's off. "
      .. "Nothing is bought by picking." },
    { at = { "map" }, start = Ash("soul"), title = "What its rim says", text = "Thick: something on it can be paid right now. Thin: not yet. A small tick at the corner: you've picked it. A large tick: you have all of it. The numbers say how many of its steps you have." },
    { at = { "limbs" }, start = Ash("soul"), title = "The same as a list", text = "The cheapest branch comes first. Point at one, and it lights up on the map. A click picks it." },
    { at = { "pieces" }, start = Ash("soul"), title = "Only a part of it", text = "What there is on the branch that you clicked last. A click here picks only that, or takes it off." },
    { at = { "max" }, start = Ash("soul"), title = "Buy all I can pay", text = "Buys as much as you can pay right now, the cheapest one first. It shows what that is and asks before, because what's bought can never be taken back. Soul Essence has a button of its own on its own "
      .. "map, so it's never spent along with your ashes." },
    { at = { "auto" }, start = Ash("soul"), title = "Or by itself", text = "With this tick everything that you've picked is bought as soon as you can pay, after a prestige your saved tree first." },
    { at = { "search" }, start = Ash("soul"), title = "Look for something", text = "By the name or by what it does: \"rested\", \"speed\" or \"gold\". Only the branches that have it stay, and the spot lights up." },
    { at = { "endless" }, start = Ash("endless"), title = "The endless ones", text = "They never end, so they're for whatever is left over. Pick ranks with +1, +10 or Max, and buy them below." },
    { at = { "theirs" }, start = Ash("soul"), title = "Ebonhold's own window", text = "For the stars of your class, and for choices between several. The settings have a tick if you'd rather always have that one." },
  } },
  { name = "echoes", title = "My Echoes", page = "echoes", steps = {
    { at = { "views" }, start = Mine("mine"), title = "Four tabs", text = "What you have in this life, how far your build is, every Echo of your class, and your loadouts." },
    { at = { "hall" }, start = Mine("mine"), title = "Pick one", text = "The color of the rim is its quality. A tick: your build has it. A padlock: it comes along into your next life. \"Pictures\" shows more of them at once." },
    { at = { "filters" }, start = Mine("mine"), title = "Find what you need", text = "Search by the name or by what an Echo does, and pick a quality, a role, or only those that need a tome. The last list is the order." },
    { at = { "card" }, start = Mine("some"), title = "What it does", text = "Click a quality, and you read what that one does. Below it stands whether your build wants it, and where its tome comes from." },
    { at = { "acts" }, start = Mine("some"), title = "And what you can do", text = "Keep it for your next life, put it on your build, swap a stack for a new choice of three, or upgrade it: with a cheap draw that can go wrong, or for certain with 250 or 500 orbs. Whatever costs something asks before." },
    { at = { "several", "sum" }, start = Mine("mine"), title = "Several at once", text = "\"Swap several for orbs\": click all that shall go, one orb for each of them. One more button marks what your build doesn't want." },
    { at = { "shelf" }, start = Mine("mine"), title = "For your next life", text = "Up to six places, one more with each milestone of Soul Ashes. With the tick the important ones of your build are locked by themselves." },
    { at = { "loads" }, start = Mine("loads"), title = "Loadouts", text = "Each one is a set of Echoes of its own. \"Play this one\" switches to it, and the others wait for you. One more costs gold, and then all of your characters have it." },
  } },
  { name = "friends", title = "Friends and guild", page = "friends", steps = {
    { at = { "views" }, title = "Three lists", text = "Your friends, your guild, and players that you look for. The keys for the game's own window open this one now." },
    { at = { "list" }, title = "Click somebody", text = "A full dot means online, an empty ring offline. A small bull at the right means that this player has Bull Necessities by Moophisto, too, and those can tell you everything about their build." },
    { at = { "card" }, skip = Alone, start = Somebody, title = "Talk to them", text = "\"Whisper\" opens Moo Chat, \"Invite\" asks into your group. \"More\" has notes, friends, and what your rank in the guild allows." },
    { at = { "from", "again" }, skip = Alone, title = "How sure it is", text = "This line says where the build is from: told by the player's own addon, or put together from what others have seen." },
    { at = { "tabs" }, skip = Alone, title = "What they play", text = "Echoes, affixes, gear, stats, talents and glyphs, each on a tab. Nothing changes for you by looking." },
    { at = { "take", "whole", "body" }, skip = Alone, title = "Play it, too", text = "\"Follow this build\" puts it into your list and goes by it. That's all it takes to play what your friend plays." },
  } },
  { name = "vendor", title = "Vendor", page = "vendor", steps = {
    { at = { "goods" }, title = "What he sells", text = "Everything in one list, with a search above it. What you've learned already, and what isn't for your class, says so." },
    { at = { "card" }, title = "Click a thing", text = "Then choose how many, and the button says what they cost together. A right-click in the list buys one right away." },
    { at = { "bags" }, title = "Your own bags", text = "The dearest things first. A click sells one, and a right-click puts it on your list \"Never\"." },
    { at = { "sell" }, title = "Or all at once", text = "Everything that your rules sell goes with one click." },
    { at = { "saves" }, title = "What's too good for him", text = "Two ticks for the gear that's never sold by itself. \"Edit rules\" has the rest: qualities, kinds, item levels, disenchanting." },
    { at = { "view" }, title = "Changed your mind?", text = "The last twelve things that you've sold can be bought back for the same price." },
    { at = { "theirs" }, skip = function() return not BN.Trader.Open() end, title = "The game's own window", text = "This button brings it up. A tick in the settings brings it back for good." },
  } },
  { name = "moomog", title = "Moomog", page = "moomog", steps = {
    { at = { "mirror" }, title = "Your mirror", text = "Your character with everything that you try on. Drag it to turn it around." },
    { at = { "places" }, title = "Pick a place", text = "Each place of your body with the look that one sees there. The cross takes a look off again." },
    { at = { "list", "box" }, title = "Click a look", text = "All that you have for this place. A click only tries it on. Without the tick above the list you see those that you don't have yet, too, and some of them can be had for coins." },
    { at = { "whole", "box" }, start = function() BN.LooksView("sets") end, title = "Whole sets", text = "The armor sets of the game. One click puts all of a set on your character here, also what you don't have yet. At the right stands how much of it you have. \"Tormented\" in the name: those are Ebonhold's own sets, the list above has them alone, too." },
    { at = { "own", "keep" }, start = function() BN.LooksView("mine") end, skip = function() return not BN.Looks.Ready() end, title = "Sets of your own", text = "Put something together and click \"Save for all my characters\". One click puts all of it on again, on every character of yours. You can have 60 of them." },
    { at = { "pays" }, start = function() BN.LooksView("looks") end, title = "Then put it on", text = "The button says what all changes cost together, and it asks once more. Gold in your Warband bank counts." },
    { at = { "sets" }, skip = function() return not BN.Looks.Ready() end, title = "Ebonhold's outfits", text = "Ebonhold keeps these for this character only. \"Save in Ebonhold's outfits\" puts what you see there, and one click tries it on later." },
  } },
  { name = "anvil", title = "Affix forge", page = "anvil", steps = {
    { at = { "pieces" }, start = function() BN.OpenPage("anvil", "gear") end, title = "Pick a piece", text = "Everything that you wear, with the affix that's on it. A tick means that it's the one your build wants there, a ring that it isn't. \"In my bags\" has the rest." },
    { at = { "affixes" }, skip = Bare, title = "Pick an affix", text = "What fits on this piece. The one that your build wants here is at the top. Your rank stands behind the name, and more of what it does is in the tooltip." },
    { at = { "put" }, skip = Bare, title = "Enhance", text = "Puts it on, after a question. When it's switched off, the words above it say what's missing: gold, an anvil, or that you haven't learned it yet." },
    { at = { "all", "sum" }, title = "All at once", text = "With a build that you follow, this button puts on everything that you've learned at rank V, each on the same piece as in the build." },
    { at = { "give" }, start = function() BN.OpenPage("anvil", "others") end, title = "Give to others", text = "Share what you know. Click the affixes, and each one gets a piece in your bags that isn't bound to you. One button puts all of them on. With a trade open, another one lays them in." },
    { at = { "learn" }, start = function() BN.OpenPage("anvil", "learn") end, title = "Learn new ones", text = "Old gear in your bags teaches you its affix, and is destroyed for that. Only rank V is offered, and it always asks before." },
    { at = { "views" }, start = function() BN.OpenPage("anvil", "unknown") end, title = "Known and Unknown", text = "Your library: what you've learned, and what's still missing. A dot marks what your build wants. For the missing ones it says where they drop, what they cost, and who can put them on for you." },
    { at = { "asks" }, skip = Whole, title = "Nobody sells it?", text = "Then ask. This button writes a question for the world chat or your guild: who can engrave what you're missing on a BoE of yours? Say how much gold you pay, or leave that empty and they tell you a price." },
    { at = { "sell" }, skip = function() return (BN.AffixesToSell() or 0) < 1 end, title = "Sell what you know", text = "All affixes that you know at rank V go up for sale with one click, in Moophisto's Tradesman Panel. You put one onto the gear of somebody else, as often as you like." },
    { at = { "theirs" }, start = function() BN.OpenPage("anvil", "gear") end, title = "Ebonhold's own window", text = "It's still there. Which one opens at an anvil is in the settings." },
  } },
  { name = "belt", title = "Toolbelt: board, vendor, loot", page = "belt", steps = {
    { at = { "tools" }, title = "What you own", text = "The tools from Ebonhold's shop. The bright ones are yours and open from anywhere, a gray one is a book that you don't have. Without the book you can still look at the page." },
    { at = { "bar" }, title = "The small bar", text = "Keeps the tools on your screen while this window is shut. A right-click on its end has what it looks like and where it unfolds." },
    { at = { "view" }, start = Tool("board"), title = "Call board", text = "All contracts in one list, with a button on each: take it, turn it in, give it up. A click on a contract for a profession shows where to get what it wants." },
    { at = { "view" }, start = Tool("vendor"), title = "Vendor: what gets sold", text = "At the left you say how much of your gear goes. At the right you see what would go right now and what it brings. A click keeps something for good, a right-click always sells it." },
    { at = { "saves" }, start = Tool("vendor"), title = "What's never sold", text = "Ebonhold's own items, materials for contracts, good gear, and BoEs in the range of item levels that you set. With Enchanting, gear can also be disenchanted instead of sold, in a range of its own." },
    { at = { "view" }, start = Tool("loot"), title = "Auto loot", text = "For Scavenger's Eye: for each quality leave, take, disenchant or destroy, and which kinds of things." },
    { at = { "view" }, start = Tool("salvage"), title = "Affixes", text = "\"Known\" is what you've learned, and \"Enhance\" puts one of those on what you wear. \"Unknown\" is what's missing: \"Buy rank V\" looks at the auction house, \"Where it drops\" leads you there. \"Learn new affixes\" "
      .. "teaches you what your bags have: that destroys the item, so it always asks." },
  } },
  { name = "farm", title = "Moo's Farm: where to get what", page = "farm", steps = {
    { at = { "search" }, title = "Look for it", text = "Cloth, leather, ore, herbs, tomes and affixes, by a part of the name. Affixes are found by what they do, too: \"strength\", for example." },
    { at = { "list" }, title = "Or pick it from the list", text = "What your contracts and your queue want stands on top. Below the materials are the tomes: those your build still needs, those for your class, and the rest. The affixes are at the end." },
    { at = { "right" }, title = "Where it is", text = "Creatures with their level, how often they have it and how many stand together. For an affix: which raids and dungeons, and the chance on each Torment." },
    { at = { "gobutton" }, title = "Lead me there", text = "Moophisto goes to the nearest group, and on to the next one when you've been there. It counts what you get. What was on before waits, and one click brings it back." },
  } },
  { name = "herdbook", title = "Moo's Herdbook: look anything up", page = "herdbook", steps = {
    { at = { "search" }, title = "Look for it", text = "A part of the name is enough, and several words in any order. Affixes are found by what they do, too. Enter opens the first one." },
    { at = { "kind" }, title = "Only one kind", text = "Pick Echoes, items, creatures or another kind, and next to it only a class, a continent or a sort of them." },
    { at = { "list" }, title = "What it has found", text = "Before you type, these are the kinds of things in here. A click opens one at the right. With the mouse on an item or an Echo you see the game's own tooltip, and Shift-click links it in the chat." },
    { at = { "right" }, title = "Its page", text = "Everything with a picture in here has a page of its own, so click on it. The two arrows go back and forth, and some pages have a map and a button that leads you there." },
  } },
  { name = "path", title = "Step by step: a profession from 1 to 450", page = "path", steps = {
    { at = { "box" }, title = "Which one", text = "All 14 professions. Yours are on top, with how good you are." },
    { at = { "card" }, title = "What to do now", text = "Always one thing: go to this trainer, get so many of these, buy those, make them until you're at 60." },
    { at = { "go" }, title = "Lead me there", text = "Moophisto goes ahead to every place, and the pointer says what to do there. When you have enough he goes on to the next step by himself." },
    { at = { "sources", "about" }, title = "Where the materials come from", text = "Once you have the profession, you choose here: get them yourself, or buy them from other players. For Cooking also meat or fish." },
    { at = { "way" }, title = "The whole way", text = "Every step up to 450, with the ranks that a trainer teaches. A tick is done, and the dot is where you are. Put the mouse on one to see what it takes." },
  } },
  { name = "school", title = "Moo School: how Ebonhold works", page = "school", steps = {
    { at = { "ways" }, title = "How you want to learn it", text = "Bit by bit: only a few modules at first, and a small card for each new thing that you run into. Or everything right away. You can change that whenever you like." },
    { at = { "box" }, title = "The whole guide", text = "Every part of the game, by topic. A dot: you've run into it and haven't read about it yet. A tick: you've read it." },
    { at = { "card" }, title = "One lesson", text = "A few sentences for each. Some have a button that takes you to the right place." },
    { at = { "next", "card" }, title = "Read all of it", text = "This goes on to the next one, from the first Echo to the Endless steps." },
    { at = { "full", "again" }, title = "The modules", text = "Bit by bit, the ones that you don't need yet come in with their lesson, and one click down here brings all of them. \"Change how I learn\" asks once more how you want to begin, and which modules you want." },
  } },
  { name = "bossmods", title = "Moo's Bossmods: timers for bosses", page = "bossmods", steps = {
    { at = { "place" }, title = "Where", text = "All raids and dungeons. The one that you're in right now says so." },
    { at = { "bosses" }, title = "Who", text = "Its bosses, and how often you've defeated each of them." },
    { at = { "spells" }, title = "What he does", text = "Each skill, what you do about it, and when it comes. A number with a dot was measured here, the others are from the original game. A click on a line hides it, and another one brings it back." },
    { at = { "bars" }, title = "What you see of it", text = "Bars for what comes next, big words for what to do right now, and sounds." },
    { at = { "try" }, title = "Try it", text = "Half a minute of a made-up fight. Next to it you can move the bars and the words to where you want them." },
    { at = { "pull" }, title = "Pull", text = "A countdown that everybody in your group with this addon sees." },
  } },
  { name = "fishing", title = "Moo's Fishing: one key for it", page = "fishing", steps = {
    { at = { "how" }, title = "How it works", text = "One key throws out the line. Then put the mouse on the bobber, and when it splashes the same key reels in." },
    { at = { "key" }, title = "Your key", text = "Click here and press the key that you want. Without one, the big button throws out the line, and a right-click on the bobber reels in." },
    { at = { "box" }, title = "The counters", text = "What you've caught, what got away, and how much that is in an hour. For this session or for all time, and for each zone." },
    { at = { "list" }, title = "Your catch", text = "Everything that has come out of the water, with what it's worth." },
  } },
  { name = "portal", title = "Moo's Portals: Demonic Portals", page = "portal", steps = {
    { at = { "how" }, title = "How a portal works", text = "Give half of your life to open it, survive about 75 seconds within 100 yards, and everybody who survives opens a cache." },
    { at = { "box" }, title = "Can you open one?", text = "After each one you're drained for about fifteen minutes. This says how long it still takes." },
    { at = { "list" }, title = "The open ones", text = "On the continent that you're on, the nearest first, with the waystone that's closest." },
    { at = { "zone" }, title = "Only one zone", text = "Pick \"The zone I'm in\", and Moophisto only leads you to those around you. Or pick a zone by its name, or all of them." },
    { at = { "go" }, title = "Lead me there", text = "Moophisto points the way. \"Skip it\" takes the next one, for example when somebody else is there already." },
  } },
  { name = "chat", title = "Moo Chat: whispers, guild, world", page = "chat", steps = {
    { at = { "tabs" }, title = "The tabs", text = "Main has all of it in one, the world chat, too. Trade and other channels have a tab of their own. A number says how many lines are new." },
    { at = { "herd", "tabs" }, skip = function() return not BN.CanAskHerd() end, title = "The Herd", text = "The place for help: everybody in there has this addon. Ask what you don't know, and answer what you do. Its tab flashes until you've read what's new. In the windows of the modules a small button at the top asks there, with a link to that window." },
    { at = { "side" }, title = "One talk per player", text = "The newest on top, kept for 30 days. Type a name above the list to write to somebody new. Pull at the line next to the names for more or less room, and a click on it folds them away." },
    { at = { "talk" }, title = "What was said", text = "A click on a name opens the talk with that player. When somebody isn't online, your message can wait until he's back. The small button in the corner lets you mark and copy the text." },
    { at = { "alts", "talk" }, title = "All of their characters", text = "The button with the two heads shows all characters of that player, and with players who have this addon it's one talk with all of them by itself, as soon as you've both written something. Your messages find the one that's online, and all characters of yours have the talk. You both see each other's names then. /bull alts off ends that." },
    { at = { "write", "talk" }, title = "Write", text = "Enter brings you here, in the tab that you were in last. The number at the end counts the letters, and a long text goes out as two messages, or as many as it takes. Typos are fixed while you write, and Backspace brings your own word back. Commands like /roll work here, too. Tab takes the next one who's going to read it. The small Moophisto at the end shows whether that player has this addon." },
    { at = { "emotes" }, skip = function() return not BN.opt.emotes end, title = "Quick emotes", text = "A click does one. The arrow next to it picks another one for that place, and \"Add\" makes room for more." },
    { at = { "peek", "talk" }, title = "Don't miss the others", text = "While you're in a talk with one player, the last lines of Main stay above it, and tabs with something new light up. Below, under Choices, it can also bring you back to Main by itself." },
    { at = { "share", "write", "talk" }, title = "Show somebody something", text = "The open book links your build, a macro of yours or any window of this addon. Whoever has the addon, too, clicks on it and lands right there. #BN turns into its name and version." },
    { at = { "ticks" }, start = function() BN.ChatChoices(true) end, title = "What it may do", text = "\"Hide the game's own chat\" makes this the only one: then it stays on your screen, and you see the game through it while you don't write." },
    { at = { "small" }, start = function() BN.ChatChoices(false) end, title = "The small window", text = "The same, in a window that you can leave open while you play. Pull at its lower right corner for another size." },
  } },
  { name = "maker", title = "Macro Maker: macros without typing", page = "maker", steps = {
    { at = { "rows" }, title = "One line for each skill", text = "Open your spellbook with P and drag a skill onto here, or click for a list. Trinkets and items out of your bags work, too." },
    { at = { "ways" }, title = "How they go together", text = "All at once for your big moments, one after the other, or the first that fits. Each line can also have a word of its own: \"and also\", \"otherwise\" or \"next press\"." },
    { at = { "on", "rows" }, title = "Who it goes to", text = "Whoever your mouse is over, your focus or yourself, and your target stays the same." },
    { at = { "ifs", "rows" }, title = "Its \"if\"", text = "Shift is held, you're in a fight, it's an enemy: a click opens all of them, joined with \"and\" and \"or\"." },
    { at = { "does" }, title = "In plain words", text = "Here stands what your macro does, and what's wrong with it. The question mark says what no macro can do." },
    { at = { "examples" }, title = "Begin with an example", text = "Eight macros that many players use. Click on the yellow lines and pick your own skills for them." },
    { at = { "put" }, title = "On your bar with one click", text = "It hangs on your mouse, drop it on an action bar. When you change it in here later, the same button changes the one on your bar." },
  } },
  { name = "goals", title = "Moo's Goals: what to do today", page = "goals", steps = {
    { at = { "goals" }, start = function() BN.Today.Turn("today") end, title = "What do you want today?", text = "Pick a goal: ashes, shards, gold, better gear and so on. It remembers what you've picked." },
    { at = { "ways" }, title = "The three best ways", text = "The first one is the best one for you. The large number is what it has paid you in an hour so far, because I count along while you play. As long as there's no number the order is what experienced players say." },
    { at = { "first" }, title = "One click begins it", text = "The button opens the dungeon finder, sends Moophisto to the next portal, or takes you to the page that helps with it." },
    { at = { "more" }, title = "What helps permanently", text = "This one isn't quick, but it makes all of the others worth more." },
    { at = { "card" }, start = function() BN.Today.Turn("ready") end, title = "Am I ready?", text = "Players with this addon tell each other how far they've got. So here's what those with about your gear and your prestige have managed, and what it takes for the next step." },
    { at = { "top" }, title = "Do this first", text = "What brings you the most right now. The large button takes you to where you can change it." },
    { at = { "list", "fine" }, title = "What else is missing", text = "The rest, in the order that it helps. What's fine already only stands below it with its name." },
    { at = { "tabs" }, start = function() BN.Today.Turn("today") end, title = "The other tabs", text = "\"Activities\": say what you want to do, and only the modules for that stay. \"After level 80\" is the guide by Redox, and \"Prestige\" says how far your next one is." },
    { at = { "pin" }, start = function() BN.Today.Turn("today") end, skip = function() return not BN.Today.CanPin(BN.Today.Goal()) end, title = "Keep it in sight", text = "With this tick your goal stays on the sign next to Moophisto, with what comes next and how far you are. In a fight it's gone, and also while he leads you somewhere." },
    { at = { "ask" }, title = "A question at the login", text = "With this tick the window comes up when you log in. Without it you find it on the small bar, or with /bull goals." },
  } },
  { name = "mooquest", title = "MooQuest: all your objectives", page = "mooquest", steps = {
    { at = { "bar" }, start = Unfold, skip = NoList, title = "Everything that's to do", text = "One list for all of it: the dungeon that you're in, the Spirit Healer's contract, the call board, professions, events, raids and your quests. Each part has a sign and a color of its own." },
    { at = { "bar" }, start = Unfold, skip = NoList, title = "One click, and Moophisto leads", text = "Click a line, and he takes you there. The small arrow turns with you, and behind it stands how far it is, how often you can still do it, and what it pays. A right-click has the rest." },
    { at = { "bar" }, start = Unfold, skip = NoList, title = "Take it, turn it in", text = "The small button next to the title of the call board takes everything that it has for this zone, and turns in what's done. In a dungeon it does the same for that one." },
    { at = { "bar" }, start = Unfold, skip = NoList, title = "Put it where you like", text = "Drag it by its title, and pull at its lower corner to make it wider or higher. A click on a part folds it up, and in a fight nothing in there moves." },
    { at = { "first", "last" }, start = function() BN.OpenPage("mooquest", "how") end, title = "What it shows", text = "One tick for each part. Hold your mouse over one, and it says what belongs to it." },
    { at = { "list" }, start = function() BN.OpenPage("mooquest", "log") end, title = "Your whole quest log", text = "All that you've taken, sorted by what it is. A click leads you there, a right-click has the rest. What isn't in the list on the screen says so." },
    { at = { "take", "turn" }, start = function() BN.OpenPage("mooquest", "log") end, title = "Both with one click", text = "Take what's here, and turn in what's done." },
    { at = { "own" }, title = "Ebonhold's list instead?", text = "Without this tick Ebonhold's own list is back. The small cog at the top of both lists does the same." },
  } },
  { name = "nodes", title = "Herbs, ore, chests and pools", page = "nodes", steps = {
    { at = { "list" }, title = "What's around you", text = "The nearest ones first: whether somebody has seen one there, how likely it is, or when the next one is due after somebody has gathered it. Everybody with this addon tells the others." },
    { at = { "sorts" }, title = "Pick what you want to see", text = "The same goes for the map over the screen and the world map. A small dot is a place where one can come up, a picture has been seen there, and gray with a clock has been gathered." },
    { at = { "track" }, title = "Switch the tracking by itself", text = "The game only finds one kind of thing at a time. So Find Herbs, Find Minerals and Find Fish take turns by themselves, the more often the faster you move." },
    { at = { "go" }, title = "From node to node", text = "Moophisto leads you to the nearest one that should be there, and then to the next. A click on a line begins with that one." },
  } },
  { name = "meter", title = "Moo's Meter: who does how much", page = "meter", steps = {
    { at = { "people", "list", "none" }, start = function() BN.OpenPage("meter", "fights") end, title = "Everybody in your group", text = "The longest bar on top. A click on somebody shows at the right where that damage comes from." },
    { at = { "shares", "skills", "none" }, title = "Skills, Echoes, affixes", text = "The game only says the name of what an Echo sets off. Here it counts for the Echo, so you see at once which of them carry you. Hold your mouse over one for its hits." },
    { at = { "list", "none" }, title = "One fight after the other", text = "The last fights stay in the list, those against bosses longer, each with its Torment. \"All fights\" begins at zero in every new dungeon." },
    { at = { "share", "none" }, title = "Into a chat with one click", text = "Party, raid, guild, a whisper, or one line for the world chat." },
    { at = { "bars" }, title = "Bars on your screen", text = "A small window that comes up in dungeons and raids. Pull at its corner for more bars. When you have another meter it stays away, until you want it." },
    { at = { "start" }, start = function() BN.OpenPage("meter", "test") end, title = "Test your own damage", text = "At a training dummy: the time begins with your first hit and ends to the second, and only your own damage counts. /bull dps does it, too." },
    { at = { "feedOn", "feedMove" }, start = function() BN.OpenPage("meter", "feed") end, title = "What did what damage?", text = "The combat feed has one line for each skill, dot and proc: its picture and all that it has done in the last seconds. At the left is what hits you and heals you. Drag it where you like." },
    { at = { "results" }, start = function() BN.OpenPage("meter", "test") end, title = "Did it help?", text = "Every test stays here. After a new Echo or affix do it once more, and it says how many percent you've gained." },
    { at = { "logs", "logText" }, start = function() BN.OpenPage("meter", "log") end, title = "For working out builds", text = "Your own fights at level 80 are written down here with your build in each of them. Copy them into a spreadsheet, or give them to a program. Only you are in there, without your name." },
  } },
  { name = "medals", title = "Moo's Medals: permanent ash bonus", page = "medals", steps = {
    { at = { "top" }, title = "What you have", text = "Many achievements make every Soul Ash permanently worth more, for all of your characters. This is the sum of yours, and how much there is to get." },
    { at = { "which", "list" }, title = "What's missing", text = "The ones that you've nearly done are on top. The bar says how far each one is, and the number behind it what it brings." },
    { at = { "sorts", "list" }, title = "Only one kind", text = "Raids, Torment, collections and so on. Next to it you choose what comes first: the closest ones, or those that bring the most." },
    { at = { "box", "top" }, title = "What to do for it", text = "Click one, and this says what it wants, with everything that's still missing. For some there's a button that takes you to the place or to the page that helps with it." },
    { at = { "pin", "list" }, title = "Keep an eye on it", text = "The small medal at the end of a line puts it on a list on your screen, so that you see it grow while you play. Up to eight of them." },
    { at = { "small", "pops" }, title = "The small list", text = "Without any marks it shows the five that you're closest to. /bull medals list shows and hides it." },
  } },
  { name = "mooui", title = "New to MooUI?", page = "mooui", about = "A look of its own for your screen: the health bars, your short buffs, your bars, the line at the bottom, and how to move all of it.", steps = {
    { at = { "cards" }, start = function() BN.MooUI.Turn("styles") end, title = "Three looks", text = "One for melee, one for casters, one for ranged classes. The green words say which one fits you best. A click on one says what it's for, and the gold button puts it on your "
      .. "screen." },
    { page = "screen", at = { "player" }, skip = NoMooUI, start = Examples, title = "You", text = "Your health, your mana or rage, and above it your name, your Torment and your prestige. When your health is low all of it gets red. A right-click has the game's own menu, as ever." },
    { page = "screen", at = { "target", "player" }, skip = NoMooUI, start = Examples, title = "Your target", text = "It's the mirror image of you. Horns at its corners: it's an elite, and with big ones a boss. In a group it glows red when it's after you, and otherwise its upper edge says whom it hits." },
    { page = "screen", at = { "procs", "player" }, skip = NoMooUI, start = Examples, title = "Your short buffs", text = "Most Echoes work for a few seconds and are gone again. Here you see them large, with the seconds that are left in the middle and the stacks in the corner. Each one keeps its place as long as it's there." },
    { page = "screen", at = { "effects", "target" }, skip = NoMooUI, start = Examples, title = "Your effects on your target", text = "Your DoTs and curses. What runs out first is at the bottom, and its whole row turns red when it's time for it again." },
    { page = "screen", at = { "cast", "swing" }, skip = NoMooUI, start = Examples, title = "What you cast", text = "The red part at the end is the time until the server hears of it. The next spell can be pressed there already, and nothing gets lost." },
    { page = "screen", at = { "bar1" }, skip = NoMooUI, title = "Your bars", text = "Everything on them is where it was, and all keys work as before. A red picture is too far away. Two more hide at the right edge of the screen until the mouse is there, and so does the game's menu with your bags in "
      .. "the corner." },
    { page = "screen", at = { "line" }, skip = NoMooUI, title = "One line instead of many buttons", text = "Torment, ashes, orbs, the dungeon lockout and more. A click on one opens what belongs to it. The page \"Show and hide\" says what the line shows." },
    { page = "screen", at = { "bull", "line" }, skip = NoMooUI, title = "The menu", text = "Click it for your favorite modules and a search for everything else. A right-click on it moves things around: drag them, the wheel makes them bigger or smaller." },
    { at = { "ticks" }, start = function() BN.MooUI.Turn("pieces") end, title = "What you don't need goes", text = "One tick for each thing on your screen, and one for each number on the line. Point at one to see what it is. \"Add a bar\" makes one more, for whatever doesn't fit on the others." },
    { at = { "list" }, start = function() BN.MooUI.Turn("market") end, title = "The marketplace", text = "Layouts of other players. \"Try it\" shows one on your screen at once, and one click brings yours back. Share yours, too, and see how many like it and use it." },
  } },
  { name = "elv", title = "ElvUI: next to this addon", page = "elv", steps = {
    { at = { "switch" }, title = "On, off, or how to get it", text = "ElvUI belongs to its own makers, so it isn't in here. When you have it, this button switches it on and off. When you don't, it shows where it is." },
    { at = { "good" }, title = "Texts for its bars", text = "Your Torment, your Soul Ashes and the dungeon lockout below its right chat, with one click. A click on them opens the page for it." },
    { at = { "place" }, title = "Or each of them where you want it", text = "What stood there before comes back as soon as you take ours away again." },
    { at = { "frames" }, title = "Who's on which Torment", text = "The frames of your target and your group say it, together with the prestige, as soon as it's known." },
  } },
  { name = "stable", title = "Moo's Stable: mounts, companions and prestige", page = "stable", steps = {
    { at = { "tabs" }, title = "Three tabs", text = "Your mounts, your companions, and your prestige. The number says how many you have, and how many there are." },
    { at = { "list" }, start = Barn("mounts"), title = "Your mounts", text = "A click shows one at the right, and a second click or a right-click takes it. You can drag each of them onto an action bar." },
    { at = { "like", "list" }, start = Barn("mounts"), title = "The horseshoe", text = "Click it on those that you like best. They come first, and the random button only takes those." },
    { at = { "ways" }, start = Barn("mounts"), title = "Flying or ground", text = "Only those that fly, or only those that don't. One more click shows all of them again. The random button only takes what the list shows." },
    { at = { "random" }, title = "Any mount", text = "One of them by chance, one that flies where you can fly. \"As a macro\" gives you a button for your action bar that does the same. While you're on one, it takes another." },
    { at = { "which" }, title = "What's missing", text = "\"Missing\" shows those that you don't have yet, and at the right stands where each of them comes from: vendor, boss, quest or profession." },
    { at = { "along", "list" }, start = Barn("pets"), title = "Companions", text = "The same for companions. With the tick at the bottom one of them comes along by itself." },
    { at = { "ranks" }, start = function()
      BN.Prestige.Turn(false)
      Barn("prestige")()
    end, title = "Your rank", text = "Each prestige counts, and after some of them you get a rank with a mount, looks or a title. This is how far it is to the next one." },
    { at = { "ashes" }, title = "Enough ashes", text = "A prestige needs a certain amount of ashes that you've banked, by an offering or at the end of a run. Spent or not, they're gone after it, on every character." },
    { at = { "shards" }, title = "And enough shards", text = "They become Soul Essence. That buys the Prestige branch of the tree, and no prestige ever takes it back." },
    { at = { "table" }, title = "All 75 of them", text = "A table with what each prestige takes and gives, and how many ashes and shards you still need until then. You can calculate with other numbers, too." },
    { at = { "lines" }, title = "What to do before", text = "Your tree should be saved, so that one click buys it back. Ashes that are left go into the endless ones: those stay." },
    { at = { "auto" }, title = "Afterwards", text = "With this tick your skill tree comes back by itself, step by step, as your ashes do." },
  } },
  { name = "ranks", title = "MooRanks: your guild's ranks", page = "ranks", about = "MooRanks has a window of its own, and its own walkthrough: new ranks anywhere in the list, removing ranks, and promoting many members at once.", run = function()
    BN.WalkElsewhere("MooRanks") end },
  { name = "crafts", title = "Professions", page = "crafts", about = "Moophisto's Tradesman Panel has this one: recipes, the queue, what your alts can make, cooldowns and the Tormented Artisan guide.", run = function()
    BN.WalkElsewhere("crafts") end },
  { name = "money", title = "MooMoney: gold while you farm", page = "money", about = "Moophisto's Tradesman Panel has this one: a small bar that asks what to do with your loot, and which of the shop's books it works with.", run = function()
    BN.WalkElsewhere("money") end },
  { name = "panel", title = "Moophisto's Tradesman Panel", page = "panel", about = "It has a list of its own with a walkthrough for every job: buying and selling, affixes, tomes, DP market, services, gold and mail.", run = function()
    BN.WalkElsewhere("panel") end },
}

table.insert(BN.TOURS, { name = "atlas", title = "Moo's Map: the world, and what's where", page = "atlas", steps = {
  { at = { "map" }, title = "The map", text = "Turn the wheel to make it bigger, and hold the mouse button down to pull it around. A click picks a place, a double-click lets Moophisto lead you there, and a right-click goes back to the continent." },
  { at = { "layers" }, title = "What's on it", text = "One click shows or hides a kind of place. Each has a sign of its own, and the number says how many there are on this map. Rares, herbs and ore, and Spirit Healers are off until you want them." },
  { at = { "marks" }, title = "Your bookmarks", text = "Zones, waystones and any other place, in folders of your own. World Tour is there from the start: the waystones for all raids that are open. What you haven't found yet is gray, and a click lets Moophisto lead you there. \"Bookmark\" on the card puts a place into a folder." },
  { at = { "search" }, title = "Find anything", text = "Zones, waystones, dungeons, contracts, rare creatures and your own pins, on all maps at once." },
  { at = { "card" }, title = "What you can do there", text = "What you've picked stands here, with the buttons for it: the way there, the nearest waystone, a link for the chat, or a pin of your own. Where many signs would lie on each other there's one with their number, and then their names stand here." },
  { at = { "game" }, title = "The game's map is still there", text = "This button opens it. Your map key opens Moo's Map. If you'd rather have the game's map there, take the tick out of \"Moo's Map opens with the map key\" in the settings." },
} })

table.insert(BN.TOURS, { name = "moodex", title = "Moodex: gotta mount 'em all", page = "moodex", steps = {
  { at = { "grid" }, title = "Every mount that there is", text = "Each has its number and its picture. The horseshoe means that it's yours, and the wheel turns the pages." },
  { at = { "kind" }, title = "Where they come from", text = "Only those from vendors, bosses, quests, achievements and so on. Next to it you can have only those that fly." },
  { at = { "card" }, title = "How to get it", text = "Who has it, what it costs, and how often it drops. That's from the original game, and the line at the bottom says whether Ebonhold's own list has it, too." },
  { at = { "go" }, title = "Lead me there", text = "Moophisto leads you to whoever sells it, or to the door of the dungeon." },
} })

-- only hunters have that page
if select(2, UnitClass("player")) == "HUNTER" then
  table.insert(BN.TOURS, { name = "zoo", title = "Moo's Zoo: find your pet", page = "zoo", steps = {
    { at = { "kinds" }, title = "The families", text = "Devilsaurs and worms come first. Some say \"exotic\": those take the last talent of the tree Beast Mastery." },
    { at = { "list" }, title = "Its beasts", text = "Those that you can tame now come first. Each says its level, and whether it's elite or rare." },
    { at = { "look" }, title = "A look that you like", text = "Only the white ones, for example. Next to it you can have only those of the zone that you're in." },
    { at = { "go" }, title = "Lead me there", text = "Moophisto leads you from one of its places to the next, and tells you as soon as one is close." },
  } })
end

-- in the tour: a module that's switched off has nothing to show
for _, step in ipairs(BN.TOURS[1].steps) do
  local page, skip = step.page, step.skip

  if page then
    step.skip = function() return not BN.Switch.On(page) or BN.School.Holds(page) or skip ~= nil and skip() end
  end
end
