-- Find: one line to type in, and it finds everything that this addon has, whether it's a module, a setting, a command, a mount, an Echo, an affix, a medal, a build, or an answer from Moo School. It takes a question in
-- plain words, too: the words that say nothing are left out, and what's left is looked up. No game client can talk to an AI. So for everything that isn't in here there's a text about your character to copy, and
-- one can paste that into any AI outside of the game.
--
-- BN.Seek.Find(words) gives the list, best one first: { kind, title, text, score, run = what a click does, button = words for it, icon, moo }. PageSeek.lua shows it.

local _, BN = ...

local Echoes = BN.Echoes
local min = math.min
local concat, sort = table.concat, table.sort
local find, format, gmatch, gsub, lower, match, sub = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local MOST = 60                         -- so many of them at most
local FEW = 14                          -- and so many of the kinds that have hundreds
local ENOUGH = 0.6                      -- of a long question so many of its words have to be in there

local Seek = {}

BN.Seek = Seek

-- words that say nothing about what somebody looks for, in the four languages
local EMPTY = {}

for word in gmatch("a about all an and any are at be bn bull can could did do does ebonhold find for from get give go have help how i if in into is it its like make me moo my need of on one or please "
  .. "should show some tell that the their them there these this to up use want was what when where which who why will with work works would you your see look looking search searching best way again still just really somebody "
  .. "comment ou est le la les un une des du de pour que quoi je mes mon ma avoir faire puis dans avec et sur trouver "
  .. "wie wo was ist der die das ein eine einen ich mein meine kann man mit und oder für finde finden bekomme bekommen mache machen gibt es "
  .. "où à ai obtenir obtiens trouve fais fait veux voir marche habe hat will sehe seh brauche funktioniert geht "
  .. "como donde que es el los las una uno mi mis para con en y o puedo hacer conseguir encontrar tengo cómo dónde qué está hay hago consigo quiero veo funciona del al", "%S+") do
  EMPTY[word] = true
end

-- What people say, and what it's called here. A word of theirs also counts as each of those.
local ALSO = {
  wintergrasp = "siege", wg = "siege wintergrasp", pvp = "siege wintergrasp", battle = "siege wintergrasp",
  today = "goals", goal = "goals", progression = "goals", requirement = "ready", requirements = "ready", readiness = "ready", strong = "ready stronger", ah = "auction", auctions = "auction", bank = "piggy", warband = "piggy", guildbank = "bank", lockouts = "raid", lockout = "raid timer", cooldown = "timer", dps = "meter", damage = "meter", recount = "meter",
  details = "meter", skada = "meter", whisper = "chat", pm = "chat", wim = "chat", mount = "mounts", dismount = "mounts", horse = "mounts", pet = "companions", pets = "companions", collection = "mounts companions",
  collections = "mounts companions", achievement = "medals", achievements = "medals", transmog = "looks", mog = "looks", leveling = "moovelong level", levelling = "moovelong level", level = "moovelong",
  quest = "contract", quests = "contract", callboard = "board contract", board = "contract", reroll = "roll", rerolling = "roll", swap = "orbs", orb = "orbs", talent = "talents", spec = "talents", glyph = "glyphs",
  enchant = "affix", anvil = "affix", ash = "ashes", shard = "shards", respec = "talents", junk = "vendor", sell = "vendor auction", disenchant = "dust", delete = "delete", arrow = "pointer", minimap = "map",
  dungeon = "dungeons", raids = "raid", raid = "raids", instance = "instances", reset = "instances", farm = "farm", casino = "cowsino", gamble = "cowsino", poker = "cowsino", ["break"] = "stop", off = "stop",
  addon = "module", ui = "mooui windows elvui", interface = "mooui windows elvui", layout = "mooui", layouts = "mooui", frames = "mooui", unitframes = "mooui", castbar = "mooui", procs = "mooui", gryphons = "mooui", dragonui = "mooui", bars = "bar", die = "death", dead = "death", died = "death", stone = "waystone", teleport = "waystone", tp = "waystone", travel = "waystone", waypoint = "waystone",
  tome = "tomes", money = "gold", craft = "professions", profession = "professions", same = "lives", last = "lives", previous = "lives", past = "lives", history = "lives", life = "lives", old = "lives",
  copy = "copy chat", paste = "paste chat", bags = "bag", inventory = "bag", backpack = "bag", slots = "bag", smithing = "blacksmithing professions", trainer = "learn profession", herbs = "herbalism nodes", herb = "nodes", ore = "mining nodes", mining = "ore", node = "nodes herbs", vein = "ore nodes", tracking = "track nodes", gather = "nodes", gathering = "nodes", castsequence = "macro",
  sequence = "macro", macros = "macro", rotation = "skills macro", leather = "skinning", fish = "fishing", jc = "jewelcrafting",
}

-- and the same in the other three languages, for what most people ask about. The lessons keep Ebonhold's own names.
for word, too in gmatch("kugel:orbs kugeln:orbs orbe:orbs orbes:orbs asche:ashes cendres:ashes cendre:ashes ceniza:ashes cenizas:ashes splitter:shards éclats:shards fragmentos:shards reittier:mounts reittiere:mounts "
  .. "monture:mounts montures:mounts montura:mounts monturas:mounts begleiter:companions compagnon:companions mascota:companions mascotas:companions tod:death sterben:death tot:death mort:death mourir:death "
  .. "muerte:death morir:death bank:piggy banque:piggy banco:piggy post:mail briefkasten:mail courrier:mail correo:mail verlies:dungeons donjon:dungeons donjons:dungeons mazmorra:dungeons mazmorras:dungeons "
  .. "schlachtzug:raid schlachtzüge:raid banda:raid affixe:affix affixes:affix afijo:affix afijos:affix einstellung:settings einstellungen:settings réglages:settings options:settings ajustes:settings opciones:settings "
  .. "oberfläche:mooui interfaz:mooui stufe:level leveln:level niveau:level nivel:level talente:talents talent:talents talentos:talents gilde:guild guilde:guild hermandad:guild karte:map carte:map mapa:map beruf:professions berufe:professions "
  .. "métier:professions métiers:professions profesión:professions profesiones:professions verkaufen:sell vendre:sell vender:sell kaufen:buy acheter:buy comprar:buy portale:portal portail:portal portails:portal "
  .. "portales:portal sperren:lock verrouiller:lock bloquear:lock vertrag:contract verträge:contract contrat:contract contrats:contract contrato:contract contratos:contract erfolge:medals logros:medals "
  .. "schaden:meter dégâts:meter daño:meter gold:gold or:gold oro:gold tomes:tomes tomos:tomes tomo:tomes glyphen:glyphs glyphes:glyphs glifos:glyphs", "([^%s:]+):(%S+)") do
  ALSO[word] = ALSO[word] and ALSO[word] .. " " .. too or too
end

local KINDS = { page = { "Module", 5 }, lesson = { "Guide", 4 }, panel = { "Tradesman Panel", 4 }, tour = { "Walkthrough", 2 }, run = { "Command", 2.5 }, set = { "Setting", 2 }, build = { "Build", 3 },
  mount = { "Mount", 1 }, pet = { "Companion", 1 }, echo = { "Echo", 1.5 }, affix = { "Affix", 1.5 }, medal = { "Medal", 0.5 }, thing = { "To farm", 1 } }

Seek.KINDS = KINDS

-- the pages of Moophisto's Tradesman Panel: { its command, title, what it's good for }
local PANEL = {
  { "sell", "Sell what's in my bags", "Post things at the auction house, with a price that brings more than a vendor pays." }, { "mine", "My auctions", "What's up for sale, what has been undercut, and take it back." },
  { "sold", "Sold at the auction house", "A log of everything that you've sold, with the day and the price." }, { "clean", "Clean up", "Junk, old quest items and what's better at a vendor." },
  { "money", "MooMoney", "While you farm: what you pick up goes up for sale, into a bank or to a vendor, also during a fight." },
  { "auto", "Auto-sell list", "Things that you never keep: sold or disenchanted by themselves. The loot of the Violet Hold is ready for a tick." },
  { "delete", "Moo Delete", "Things that get deleted as soon as you've looted them, like Dream Shards and Infinite Dust." }, { "buy", "Buy at the auction house", "Search, prices, and one click to buy." },
  { "affixes", "Affixes for sale", "Everything with an affix of rank V, and what it costs." }, { "tomes", "TomeSearch", "Tomes at the auction house, your wishlist, and Lasso Tome, which buys one as soon as it's cheap enough." },
  { "tomeranks", "TomeRanks", "Which tomes are worth the most." }, { "quests", "Lasso Quest Items", "Buys what the call board's profession contracts ask for." },
  { "market", "DP market", "Sell or buy things from the shop for gold, with an agreement in writing." }, { "services", "Services", "Runs, Torment unlocks and crafting for gold." },
  { "players", "Player market", "WTB and WTS: rare tomes and valuable things from player to player, without the fee." }, { "crafts", "Recipes and queue", "What to craft, with what it costs and what it brings." },
  { "crafts", "Learn a profession", "Blacksmithing, herbalism, skinning, fishing and all others: what they're good for, and who teaches them." },
  { "cooldowns", "Transmutes, prospecting, milling", "What's ready, and a button for the next one." }, { "mail", "Mail", "Opens all of it at once." },
  { "mail", "Expired auctions to a vendor", "Takes what nobody wanted out of the mail and sells it to a vendor." }, { "piggy", "Moo's Piggy Bank", "The Warband bank: gold and things for all of your characters, put away and taken out by itself." },
  { "bag", "One bag", "Your bags and all banks in one window, each with a color of its own, and one click puts on a bigger bag." },
  { "storage", "Storage", "Where everything lies, on all of your characters." }, { "sort", "Sort all banks", "Puts everything into the bags that are made for it." }, { "deals", "Buy without the fee", "Trade with the seller directly." },
}

-- in small letters, in the language of the windows and in English, so that both are found
local function Plain(text)
  text = text or ""

  local tongue = BN.Tongue(text)

  return lower(gsub(tongue == text and text or tongue .. " " .. text, "|c%x%x%x%x%x%x%x%x", ""))
end

local fixed, speaks                     -- everything that doesn't change while one plays, and the language that it's in

local function Add(list, kind, title, text, run, button, more)
  local one = more or {}

  one.kind, one.title, one.text, one.run, one.button = kind, title, text or "", run, button
  one.name, one.words = Plain(title), Plain(text) .. " " .. Plain(one.extra)
  list[#list + 1] = one
end

local function Command(text)
  return function() SlashCmdList.BULLNECESSITIES(text) end
end

local function Fixed()
  if fixed and speaks == BN.opt.lang then
    return fixed
  end

  local list = {}

  fixed, speaks = list, BN.opt.lang

  for _, page in ipairs(BN.AllPages()) do
    Add(list, "page", page.title .. (page.second and " " .. page.second or ""), page.tip, function() BN.OpenPage(BN.Modules.Door(page)) end, "Open it", { moo = page.moo, page = page.name, extra = page.plain })
  end

  for _, one in ipairs(BN.MOREWINDOWS) do
    if not one.panel then
      Add(list, "page", one[2], one[3], function() BN.Modules.Window(one[1]) end, "Open it", { moo = one.moo or 1, extra = one.extra })
    end
  end

  Add(list, "page", "Wintergrasp", "When the next battle begins, whether you can sign up, and who does that where.", function() BN.OpenPage("siege") end, "Open it",
    { icon = BN.Siege.SIGN, extra = "siege wg pvp battle queue" })
  Add(list, "page", "Skill tree calculator", "What any number of ranks costs, like ten more of Endless Harvest, and how many Soul Shards that takes before you prestige.", function() BN.ShowCalc() end, "Open it",
    { icon = "Interface\\Icons\\INV_Misc_Note_02", extra = "calculator calculate cost costs price ranks levels points shards essence ashes prestige endless harvest how much many need" })
  Add(list, "page", "Pick up local quests", "Everything that the call board has for the zone where you are, with one click, a key or a macro, or by itself in every zone.", function() BN.OpenPage("routes") end, "Open it",
    { moo = 1, extra = "pickup accept take all contracts board zone quest quests" })
  Add(list, "page", "Mill herbs with one key", "Tick the herbs that may go, and each press takes the next five.", function() BN.Grind.Open("mill") end, "Open it",
    { icon = "Interface\\Icons\\INV_Inscription_Tradeskill01", extra = "milling mill herb herbs pigment pigments ink inscription macro key hotkey mass bulk all auto spam" })
  Add(list, "page", "Prospect ore with one key", "Tick the ores that may go, and each press takes the next five.", function() BN.Grind.Open("prospect") end, "Open it",
    { icon = "Interface\\Icons\\INV_Misc_Gem_01", extra = "prospecting prospect ore ores gem gems jewelcrafting macro key hotkey mass bulk all auto spam" })
  Add(list, "page", "Lock your gear", "Nothing goes on or comes off without your yes. The padlock is on your character window, too.", function() BN.GearLock.Set(not BN.GearLock.On()) end, "Lock or unlock it",
    { icon = "Interface\\Icons\\INV_Misc_Key_14", extra = "gear lock equip equipment equipped wear armor weapon protect accident wrong click" })
  Add(list, "page", "Your objectives", "Contracts, bosses, professions and quests in one list at the right of your screen, in the place of Ebonhold's.", function() BN.OpenPage("mooquest") end, "Open it",
    { moo = 30, extra = "objectives quests quest tracker log list watch todo contracts bosses" })
  Add(list, "page", "Disenchant with one key", "Each press does the next thing in your bags. The list says what goes, what stays, and why.", function() BN.Dusting.Open() end, "Open it",
    { icon = "Interface\\Icons\\INV_Enchant_Disenchant", extra = "dust shard shards enchanting chain macro key salvage hotkey mass bulk all auto spam" })
  Add(list, "page", "Fight log", "Your own fights with your build in each of them, to copy into a spreadsheet or a program.", function() BN.OpenPage("meter", "log") end, "Open it",
    { icon = "Interface\\Icons\\INV_Misc_Note_01", extra = "export logs theorycraft theory craft best build json csv table data simulate" })
  Add(list, "page", "Combat feed", "One line for each skill, dot and proc, with all that it has done in the last seconds, instead of a screen full of numbers.", function() BN.OpenPage("meter", "feed") end, "Open it",
    { icon = "Interface\\Icons\\Ability_MeleeDamage", extra = "damage list floating combat text scrolling numbers feed" })
  Add(list, "page", "Mounts and companions", "Your collections, with a picture of each mount and companion, where the missing ones come from, and one button for any of those that you like.", function()
    BN.OpenPage("stable", "mounts")
  end, "Open it", { icon = "Interface\\Icons\\Ability_Mount_RidingHorse", extra = "collection collections mount pet pets ride" })
  Add(list, "page", "The same Echoes as in an earlier run", "Moo's Web has all of your past lives. Pick one at the right, and \"Save it as a build\" makes a build out of it that you can follow again.", function()
    BN.OpenPage("web", "web")
  end, "Open it", { moo = 9, extra = "last previous past old earlier life lives run history had same again build echoes before" })
  Add(list, "page", "Settings", "Which modules are on, whose windows open, what's done for you, sizes and languages.", function() BN.OpenPage("settings") end, "Open it", { moo = 1, extra = "options config language" })
  Add(list, "page", "Special Thanks", "Everybody who helped with ideas, bug reports and their own addons.", function() BN.OpenPage("settings", "thanks") end, "Open it", { moo = 22, extra = "credits contributors people who made names author creator inspired" })

  for _, lesson in ipairs(BN.LESSONS) do
    Add(list, "lesson", lesson.title, lesson.text .. (lesson.more and "\n\n" .. BN.Tongue(lesson.more) or ""), function() BN.OpenPage("school", lesson.key) end, "Open the guide", { icon = lesson.icon, lesson = lesson })
  end

  for _, one in ipairs((BN.PanelState() == "on" or BN.PanelState() == "old") and PANEL or {}) do
    Add(list, "panel", one[2], one[3], function()
      BN.OpenPanel()
      SlashCmdList.TRADESMAN(one[1])
    end, "Open it", { icon = "Interface\\Icons\\INV_Misc_Coin_02" })
  end

  for _, tour in ipairs(BN.TOURS) do
    local steps = {}

    for index, step in ipairs(tour.steps or {}) do
      steps[index] = type(step.title) == "string" and BN.Tongue(step.title) or nil
    end

    Add(list, "tour", tour.title, tour.about or concat(steps, ", ") .. ".", function() BN.Tour:Start(tour.name) end, "Walk me through it", { moo = 1 })
  end

  for _, one in ipairs(BN.HELP) do
    Add(list, "run", "/bull" .. (one[1] ~= "" and " " .. one[1] or ""), one[2], Command(one[1]), "Do it", { extra = one[1], icon = "Interface\\Icons\\INV_Misc_Note_01" })
  end

  for _, one in ipairs(BN.Settings()) do
    Add(list, "set", one.words, one.tip, function() BN.PointSetting(one.view, one.option) end, "Show me the setting", { option = one.option, view = one.view, head = one.head, icon = "Interface\\Icons\\INV_Misc_Gear_01" })
  end

  return list
end

-- what everybody has, whichever character it is
Seek.Always = Fixed

-- what's different for each character, and what there are hundreds of
local function Living(list)
  for _, build in ipairs(BN.Builds()) do
    Add(list, "build", build.name, BN.CLASSES[build.class] or "", function() BN.OpenOwnBuild(build) end, "Open it", { plenty = true, icon = "Interface\\Icons\\INV_Misc_Book_09" })
  end

  for _, echo in ipairs(Echoes.All(BN.class).list) do
    Add(list, "echo", echo.name, "", function() BN.SeekEcho(echo.name) end, "Show it", { plenty = true, icon = echo.icon, echo = echo })
  end

  for _, affix in ipairs(BN.Affixes()) do
    if BN.AffixFits(affix, BN.class) then
      Add(list, "affix", affix.name, affix.what, function() BN.OpenPage("farm", "affix:" .. affix.family) end, "Where to get it", { plenty = true, icon = affix.icon })
    end
  end

  for _, kind in ipairs({ "mounts", "pets" }) do
    for _, one in ipairs(BN.Stable.List(kind)) do
      Add(list, kind == "mounts" and "mount" or "pet", one.name, one.index and "You have it." or one.source, function() BN.SeekStable(kind, one.name) end, "Show it", { plenty = true, icon = one.icon })
    end
  end
end

local living, livedAt

local function All()
  if not living or GetTime() - livedAt > 60 or living.speaks ~= BN.opt.lang then
    living, livedAt = { speaks = BN.opt.lang }, GetTime()

    for _, one in ipairs(Fixed()) do
      living[#living + 1] = one
    end

    BN.Safe(Living, living)
  end

  return living
end

-- somebody has a new build, or another language
function Seek.Forget()
  living = nil
end

-- The words of a question that say something: { { word, other words for the same }, ... }, and whether it's a question at all
local function Words(text)
  local list, all = {}, {}
  local ask = find(text, "?", 1, true) ~= nil

  for word in gmatch(gsub(lower(text), "[%?%!%.,;:%(%)\"/]", " "), "%S+") do
    word = gsub(word, "'s$", "")
    all[#all + 1] = word

    if not EMPTY[word] then
      local one = { word }

      for other in gmatch(ALSO[word] or "", "%S+") do
        one[#one + 1] = other
      end

      -- "gifts" is in "Gift", too, and "Verträgen" in "Verträge"
      if #word > 4 and find(sub(word, -1), "[sn]") then
        one[#one + 1] = sub(word, 1, -2)
      end

      list[#list + 1] = one
    end
  end

  -- somebody who types "the" gets that
  for _, word in ipairs(not list[1] and all or {}) do
    list[#list + 1] = { word }
  end

  return list, ask or #all > #list and #all >= 3
end

-- how well a word fits to an entry: at the beginning of a word of its title, somewhere in there, or in what's said about it
local function Fits(one, words)
  local best = 0

  for index, word in ipairs(words) do
    local k = index == 1 and 1 or 0.8
    local at = find(one.name, word, 1, true)
    local points = 0

    if at then
      points = (at == 1 or find(one.name, " " .. word, 1, true)) and 10 or 6
    elseif find(one.words, " " .. word, 1, true) or find(one.words, word, 1, true) == 1 then
      points = 3
    elseif #word > 3 and find(one.words, word, 1, true) then
      points = 1.5
    end

    best = points * k > best and points * k or best
  end

  return best
end

local ORDER = { page = 1, lesson = 2, panel = 3, tour = 4, run = 5, set = 6, build = 7, echo = 8, affix = 9, mount = 10, pet = 11 }

function Seek.Find(text)
  local words, question = Words(text or "")
  local list, plain = {}, lower(strtrim(text or ""))

  if not words[1] then
    return list, false
  end

  for _, one in ipairs(All()) do
    local score, hit = 0, 0

    for _, word in ipairs(words) do
      local points = Fits(one, word)

      score, hit = score + points, hit + (points > 0 and 1 or 0)
    end

    if hit > 0 and (hit == #words or #words > 2 and hit / #words >= ENOUGH) then
      score = score * hit / #words / #words + KINDS[one.kind][2] + (one.name == plain and 12 or 0)

      -- to a question an answer comes first
      if question and one.kind == "lesson" then
        score = score + 4
      elseif question and one.kind == "tour" then
        score = score + 1.5
      end

      one.score = score
      list[#list + 1] = one
    end
  end

  sort(list, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    elseif (ORDER[a.kind] or 20) ~= (ORDER[b.kind] or 20) then
      return (ORDER[a.kind] or 20) < (ORDER[b.kind] or 20)
    end

    return a.title < b.title
  end)

  -- hundreds of Echoes and mounts mustn't push the rest off the list
  local short, count = {}, {}

  for _, one in ipairs(list) do
    count[one.kind] = (count[one.kind] or 0) + 1

    if #short < MOST and (not one.plenty or count[one.kind] <= FEW) then
      short[#short + 1] = one
    end
  end

  return short, question
end

-- what most people look for, as long as nothing has been typed
local OFTEN = { "stable", "Mounts and companions", "Moo's Piggy Bank", "tomes", "school", "Moo Delete", "chat", "tree", "raids", "meter", "routes", "level", "Settings" }

function Seek.Often()
  local list = {}

  for _, name in ipairs(OFTEN) do
    for _, one in ipairs(Fixed()) do
      if (one.page == name or one.title == name) and one.page ~= "stable" then
        list[#list + 1] = one
        break
      end
    end
  end

  return list
end

-- The text about your character for an AI outside of the game. In English, because every one of them understands that, and without the name of anybody.

local function List(names, most)
  return #names > 0 and concat(names, ", ", 1, min(#names, most)) .. (#names > most and format(" and %d more", #names - most) or "") or "none"
end

function Seek.Paper(question)
  local lines = { "I play World of Warcraft 3.3.5a on the private server Project Ebonhold. There you take one of three Echoes (lasting bonuses) with every level, and lose them when a life ends. Gear can have an affix of "
    .. "rank I to V, dungeons and raids have a difficulty called Torment, and there's a skill tree that's paid with Soul Ashes." }
  local mine, build = Echoes.Mine(), BN.Build()
  local names, off = {}, {}

  question = strtrim(question or "")
  lines[#lines + 1] = question ~= "" and "My question: " .. question or "My question: "
  lines[#lines + 1] = format("My character: %s, level %d, %s, average item level %d.", BN.CLASSES[BN.class] or BN.class, UnitLevel("player"), (BN.Torment.Now() or 1) > 1 and "Torment " .. MooLadder.Roman(BN.Torment.Now() - 1) or
    "Normal difficulty", BN.Gear.Level())

  for group, one in pairs(mine) do
    local echo = Echoes.Echo(group, BN.class)

    names[#names + 1] = echo and echo.name .. (one.count > 1 and " x" .. one.count or "") or nil
  end

  sort(names)
  lines[#lines + 1] = "Echoes that I have: " .. List(names, 60) .. "."

  if build then
    for _, wish in ipairs(build.echoes) do
      local echo = Echoes.Echo(wish.g, build.class)

      if echo and Echoes.Have(mine, wish) < Echoes.Asked(wish, build.class) then
        off[#off + 1] = echo.name
      end
    end

    lines[#lines + 1] = format("I follow a build for %s, as %s. Echoes of it that I'm missing: %s.", lower(BN.Goal(build.goal)[2]), lower(BN.Role(build.role)[2]), List(off, 40))
  end

  local worn, talents = {}, BN.Talents.Mine()

  for family, one in pairs((BN.WornAffixes())) do
    local affix = BN.Affix(family)

    worn[#worn + 1] = affix and affix.name .. " " .. (BN.ROMAN[one.rank] or one.rank) or nil
  end

  sort(worn)
  lines[#lines + 1] = "Affixes on my gear: " .. List(worn, 20) .. "."

  if talents then
    lines[#lines + 1] = format("Talents: %s, mostly %s.", (BN.Talents.Short(talents)), BN.Talents.Main({ talents = talents, class = BN.class }) or "none")
  end

  local glyphs, stats, gear = {}, {}, {}

  for _, spell in ipairs(BN.Glyphs.Mine() or {}) do
    glyphs[#glyphs + 1] = spell > 0 and BN.Glyphs.Name(spell) or nil
  end

  for _, stat in ipairs(BN.STATS) do
    local value = BN.StatNow(stat.key)

    stats[#stats + 1] = value ~= "0" and value ~= "0%" and value ~= "0.0%" and value ~= "?" and stat.name .. " " .. value or nil
  end

  for slot = 1, 18 do
    local link = slot ~= 4 and GetInventoryItemLink("player", slot)
    local name, _, _, level = GetItemInfo(link or 0)

    gear[#gear + 1] = name and format("%s (%d)", name, level or 0) or nil
  end

  lines[#lines + 1] = "Glyphs: " .. List(glyphs, 6) .. "."
  lines[#lines + 1] = "Stats: " .. List(stats, 24) .. "."
  lines[#lines + 1] = "Gear with item levels: " .. List(gear, 18) .. "."

  return concat(lines, "\n\n")
end
