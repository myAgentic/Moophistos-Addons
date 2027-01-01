-- A text about this suite for the one that Moophisto is talking to, made for that person: by what they've written in the talk and in the channels, their class and whether they have it already. (His own wish, December 31,
-- 2026.) It only exists with his own key (Bell.lua): without it there's no button, and nothing in here does anything.
--
-- It never sends anything. A click on one of the texts puts it into his line, he can change it there, and it goes out when he presses Enter.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Chat = BN.UI, BN.Chat
local find, format, gsub, lower, match, sub, upper = string.find, string.format, string.gsub, string.lower, string.match, string.sub, string.upper
local floor, max, min = math.floor, math.max, math.min
local insert, remove, sort = table.insert, table.remove, table.sort

local MOST = 240                        -- letters that fit into one message
local NAME = "by Moophisto"             -- a message with this in it was one of these texts, or as good as one
local WARM = 3600                       -- so long after their last whisper it's a talk that's going on, and nobody says "Hey" once more
local DAY = 86400
local KEEPS = 500                       -- so many names are kept of those who've had one
local FITS = 3                          -- from this many points on a topic has something to do with what they've written

local Pitch = {}

BN.Pitch = Pitch

-- what one text ends with
local ENDS = { { "words", "In words", "It's free, in #addons on Ebonhold's Discord." }, { "github", "GitHub", "It's free: github.com/myAgentic/Moophistos-Addons" }, { "discord", "The Discord thread",
  "It's free: discord.com/channels/1429854156444794884/1586636054205571314" } }
local CLASSES = { WARRIOR = { "warrior", "warriors" }, PALADIN = { "paladin", "paladins" }, HUNTER = { "hunter", "hunters" }, ROGUE = { "rogue", "rogues" }, PRIEST = { "priest", "priests" }, DEATHKNIGHT = { "death knight",
  "death knights" }, SHAMAN = { "shaman", "shamans" }, MAGE = { "mage", "mages" }, WARLOCK = { "warlock", "warlocks" }, DRUID = { "druid", "druids" } }
-- what somebody does for others: a word in his line, and what that is
local SERVICES = { { "boost", "boosts" }, { "boosting", "boosts" }, { "boosts", "boosts" }, { "carry", "carries" }, { "carries", "carries" }, { "enchanting", "enchants" }, { "enchants", "enchants" }, { "portals", "portals" }, { "summons",
  "summons" }, { "affix", "affixes" }, { "affixes", "affixes" }, { "crafting", "crafting" } }

-- { key, title, saw = what one has seen of theirs, link = the window for those who have it already, words = { word -> how much it says }, texts }. {class} and {classes} are theirs, or "every" and "other players".
local TOPICS = {
  { "builds", "Builds", saw = "saw your message about builds", link = "By the Tomes", words = { build = 4, builds = 4, spec = 3, bis = 3, talents = 3, talent = 2, gear = 1, dps = 1, ["best class"] = 4, ["which class"] = 4, ["what class"] = 4,
    ["stat priority"] = 4, stats = 2 }, texts = {
    "I make an addon, Bull Necessities by Moophisto. It has the builds of the top players, and if you follow one it takes the right Echoes for you.",
    "My addon Bull Necessities by Moophisto rates {class} builds for farming and pushing: Echoes, talents, gear, glyphs and affixes.",
    "With my addon Bull Necessities by Moophisto you see what other {classes} really play, and you follow their build with one click.",
  } },
  { "farming", "Farming", saw = "saw your message about farming", link = "Moo's Farm", words = { farm = 4, farming = 4, grind = 3, grinding = 4, spot = 2, spots = 3, ashes = 2, shards = 2, drops = 2, drop = 1, mobs = 2, ["where to farm"] = 6 }, texts = {
    "My addon Bull Necessities by Moophisto knows where the good spots are, leads you there, and on to the next pack when you're done.",
    "I make Bull Necessities by Moophisto. It shows herbs, ore and chests on a see-through map and sells your junk at every vendor.",
    "My addon Bull Necessities by Moophisto says what's worth farming right now, for ashes, shards or gold, and takes you there.",
  } },
  { "routes", "Routes", saw = "saw your question in chat", link = "Moo's Routes", words = { route = 4, routes = 4, quest = 3, quests = 3, ["where is"] = 3, ["where do"] = 3, ["how do i get"] = 3, ["call board"] = 5, callboard = 5, contract = 4,
    contracts = 4, ["spirit healer"] = 4, leveling = 3, levelling = 3, lvling = 3, ["level up"] = 2, ["fastest way"] = 4, waystone = 3, waystones = 3, map = 2, lost = 1 }, texts = {
    "My addon Bull Necessities by Moophisto takes the call board's contracts in your zone and leads you from one to the next. You just fight.",
    "I make Bull Necessities by Moophisto. It has a guide from 1 to 80 that says where to go next and which Spirit Healer contract to take.",
    "My addon Bull Necessities by Moophisto puts dungeon maps over your screen, with the way to every boss. An arrow does the same outside.",
  } },
  { "panel", "Tradesman Panel", saw = "saw your message about prices", thing = "saw you're looking for %s", link = "Moophisto's Tradesman Panel", words = { wtb = 5, buying = 4, ["looking to buy"] = 5, auction = 3, auctions = 3, ah = 3, price = 3,
    prices = 3, ["how much"] = 3, worth = 2, undercut = 4, undercutting = 4, ["price check"] = 5, pc = 2, tome = 2, tomes = 2 }, texts = {
    "I make Moophisto's Tradesman Panel: auction house, mail and crafting in simple windows. It says what a thing is worth before you buy.",
    "My addon Moophisto's Tradesman Panel finds the tomes and affixes that your build is missing and says where they're cheapest.",
    "With my addon Moophisto's Tradesman Panel you sell a full bag in a few clicks. It knows the prices, and what's better off at a vendor.",
  } },
  { "selling", "Selling things, services", saw = "saw your offer in chat", thing = "saw you're selling %s", link = "Moophisto's Tradesman Panel", words = { wts = 5, selling = 5, sell = 2, ["for sale"] = 5, lfw = 5, boost = 3, boosts = 3, boosting = 4,
    carry = 3, carries = 4, service = 3, services = 4, ["your mats"] = 4, ["my mats"] = 3, tips = 1, summons = 3, portals = 1, ["dm me"] = 1, ["pst"] = 1 }, texts = {
    "My addon has a board for that. List it once in Bull Necessities by Moophisto, and everybody who has it finds you, even after you log off.",
    "Tired of typing it again and again? In my addon Bull Necessities by Moophisto your offer stays up for three days after you log off.",
    "With my addon Bull Necessities by Moophisto all your V affixes go up for sale with one click, and buyers find them without any spam.",
  } },
  { "lockout", "Dungeon lockout", saw = "saw you're stuck with the lockout", link = "Timer on the screen", words = { lockout = 5, lockouts = 5, locked = 3, ["too many instances"] = 6, instances = 3, ["per hour"] = 3, ["an hour"] = 2,
    ["10 dungeons"] = 4, ["ten dungeons"] = 4, ["instance limit"] = 5, ["dungeon limit"] = 5, ["cant enter"] = 3, reset = 1 }, texts = {
    "My addon Bull Necessities by Moophisto has a timer for that. It counts your ten dungeons an hour and tells you when the next one is free.",
    "I know that wait! My addon Bull Necessities by Moophisto shows all ten as dots on your screen, for your whole account, with a countdown.",
    "My addon Bull Necessities by Moophisto counts down to the next dungeon, and until then there's a little casino in it, just for fun.",
  } },
  { "professions", "Professions", saw = "saw your message about professions", link = "Professions", words = { profession = 4, professions = 4, prof = 3, profs = 3, jc = 3, jewelcrafting = 4, blacksmithing = 4, tailoring = 4, alchemy = 4,
    enchanting = 2, inscription = 4, leatherworking = 4, engineering = 4, mining = 3, herbalism = 3, skinning = 3, recipe = 3, recipes = 3, artisan = 4, craft = 2, crafting = 2, crafter = 3 }, texts = {
    "My addon Bull Necessities by Moophisto says for every recipe what the materials cost and what it sells for, so you see what's worth making.",
    "I make Bull Necessities by Moophisto. It has one crafting queue for all of your characters and says step by step what comes next.",
    "My addon Bull Necessities by Moophisto helps with the call board's profession quests: what they want, what you have, and what's missing.",
  } },
  { "echoes", "Echoes and rerolls", saw = "saw your message about Echoes", link = "By the Tomes", words = { echo = 4, echoes = 4, echos = 4, reroll = 4, rerolls = 4, rerolling = 5, orb = 2, orbs = 3, banish = 4, rng = 2, picks = 1 }, texts = {
    "My addon Bull Necessities by Moophisto picks, rerolls and banishes Echoes for the build you follow, right when you level up.",
    "I make Bull Necessities by Moophisto. It draws with your orbs until the right Echo comes, and you see the odds before you spend one.",
    "My addon Bull Necessities by Moophisto says which of the three cards is the best for your build and why, or takes it for you.",
  } },
  { "new", "New to Ebonhold", saw = "saw that you're new here", link = "Moo School", words = { new = 2, newbie = 5, noob = 3, ["just started"] = 6, ["started playing"] = 6, ["first time"] = 4, beginner = 5, ["new player"] = 6, ["new here"] = 6,
    ["new to"] = 5, ["im new"] = 6, ["what is"] = 1, ["what are"] = 1, ["what does"] = 2, ["how does"] = 2, ["how do i"] = 2, explain = 3, guide = 2, confused = 4, confusing = 4, help = 1 }, texts = {
    "Welcome to Ebonhold! I make an addon that explains it all while you play, Bull Necessities by Moophisto. And just ask me if you're stuck.",
    "Runs, Echoes, ashes, contracts: it's a lot at first. My addon Bull Necessities by Moophisto always says what to do next, from level 1 on.",
    "If you want a hand: my addon Bull Necessities by Moophisto leads you from 1 to 80, takes good Echoes and explains the rest as you go.",
  } },
  { "prestige", "Prestige", saw = "saw your message about prestige", link = "Prestige", words = { prestige = 5, prestiges = 5, prestiged = 5, prestiging = 5, essence = 3, ["soul essence"] = 4, ["skill tree"] = 3 }, texts = {
    "My addon Bull Necessities by Moophisto shows what every prestige takes and gives, and buys your skill tree back after it.",
    "In short: shards become Soul Essence, ashes and tree are gone, the rest stays. My addon Bull Necessities by Moophisto shows your own numbers.",
    "My addon Bull Necessities by Moophisto says whether it's worth it yet: your ashes, your shards, and what you'd get for them right now.",
  } },
  { "all", "All of it", link = "Take the tour", words = {}, texts = {
    "I make Bull Necessities by Moophisto, one addon for nearly everything here: Echoes, skill tree, routes, auction house, chat, lockouts.",
    "If you like things simple, try my addon Bull Necessities by Moophisto. It's all in one, and you switch off what you don't need.",
    "I make an all-in-one addon for Ebonhold, Bull Necessities by Moophisto. Tell me what bugs you most and I'll tell you if it helps.",
  } },
}
-- for somebody who has it: where that is
local HAS = { "you have something for that already: %s. Click it and it opens.", "have a look at %s, that's in your Bull Necessities by Moophisto. If something isn't clear, just ask me." }

Pitch.TOPICS, Pitch.ENDS, Pitch.MOST = TOPICS, ENDS, MOST

function Pitch.Allowed()
  return BN.Quick.Allowed()
end

-- What's known about somebody

local function Given()
  return BN.Under(BN.db, "pitched")
end

-- when that one has got such a text from him the last time, or nil
function Pitch.Given(name)
  return tonumber(Given()[name])
end

-- a line without the game's colors, pictures and links: their words stay
local function Plain(text)
  text = gsub(gsub(text or "", "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
  text = gsub(gsub(text, "|H.-|h(.-)|h", "%1"), "|T.-|t", "")

  return text
end

-- only the words of a line, in small letters, with a space at each end
local function Bare(text)
  return " " .. gsub(gsub(lower(Plain(text)), "['\"]", ""), "[^%w\128-\255]+", " ") .. " "
end

-- What somebody has written that's still there, the newest first: { at, text, here = in the talk with him }
local function Written(name)
  local list = {}

  for _, line in ipairs(Chat.Lines(name)) do
    if line.who == "them" and line.kind ~= "raw" then
      insert(list, { at = line.at or 0, text = line.text or "", here = true })
    end
  end

  for _, room in ipairs(Chat.List()) do
    if room.group and room.key ~= "#main" and room.key ~= "#game" then
      for _, line in ipairs(Chat.Lines(room.key)) do
        if line.name == name and line.who ~= "me" and line.kind ~= "raw" then
          insert(list, { at = line.at or 0, text = line.text or "" })
        end
      end
    end
  end

  sort(list, function(a, b) return a.at > b.at end)

  return list
end

-- the thing that a line is about: the first link in it, or a service
local function Thing(text)
  local name = match(text, "|h%[(.-)%]|h")

  if name then
    return #name <= 26 and name or nil
  end

  local words = Bare(text)

  for _, one in ipairs(SERVICES) do
    if find(words, " " .. one[1] .. " ", 1, true) then
      return one[2]
    end
  end
end

-- All topics, the one that fits best first: { topic, points, line = what they've written about it }. When nothing fits it's "All of it".
function Pitch.Sort(name)
  local list, lines, now = {}, Written(name), time()

  for index, topic in ipairs(TOPICS) do
    local one = { topic = topic, points = 0, place = index }
    local most = 0

    for at, line in ipairs(lines) do
      local words, points = Bare(line.text), 0

      for word, much in pairs(topic.words) do
        points = points + (find(words, " " .. word .. " ", 1, true) and much or 0)
      end

      -- what they've said to him counts more, and what's long ago counts less
      points = points * (line.here and 1.5 or 1) * (now - line.at > DAY and 0.4 or 1) * (at > 8 and 0.6 or 1)

      if points > most then
        most, one.line = points, line
      end

      one.points = one.points + points
    end

    if one.points < FITS then
      one.points, one.line = 0, nil
    end

    list[index] = one
  end

  local best = 0

  for _, one in ipairs(list) do
    best = max(best, one.points)
  end

  sort(list, function(a, b)
    -- with nothing to go by the general ones come first
    local first, second = best == 0 and a.topic[1] == "all", best == 0 and b.topic[1] == "all"

    if first ~= second then
      return first
    elseif a.points ~= b.points then
      return a.points > b.points
    end

    return a.place < b.place
  end)

  return list
end

-- is a talk going on with them right now?
local function Warm(name)
  local lines = Chat.Lines(name)

  for index = #lines, 1, -1 do
    if lines[index].who == "them" and lines[index].kind ~= "raw" then
      return time() - (lines[index].at or 0) < WARM
    end
  end

  return false
end

-- in the middle of a sentence
local function Small(text)
  return match(text, "^I[ ']") and text or lower(sub(text, 1, 1)) .. sub(text, 2)
end

-- The texts about one topic, see Pitch.Sort. None of them is longer than a message can be.
function Pitch.Texts(name, one)
  local topic, list = one.topic, {}
  local class = CLASSES[Chat.Class(name) or ""]
  local who, warm = BN.People.Where(name) or name, Warm(name)
  local has = BN.Meet.Has(name)
  local thing = topic.thing and one.line and Thing(one.line.text)
  local saw = one.line and not one.line.here and (thing and format(topic.thing, thing) or topic.saw) or nil
  local last = ENDS[1][3]

  for _, option in ipairs(ENDS) do
    last = option[1] == BN.opt.pitchend and option[3] or last
  end

  if has then
    local link = "[Moo: " .. topic.link .. "]"

    for index, text in ipairs(HAS) do
      list[index] = (warm and "By the way, " or "Hey " .. who .. ", ") .. format(text, link)
    end

    return list
  end

  for index, body in ipairs(topic.texts) do
    body = gsub(gsub(body, "{classes}", class and class[2] or "players"), "{class}", class and class[1] or "all")

    -- the best beginning that there's room for
    local ways = warm and { "By the way, " .. Small(body), body } or { saw and "Hey " .. who .. ", " .. saw .. "! " .. body or "", "Hey " .. who .. "! " .. body, body }

    for _, ending in ipairs({ last, ENDS[1][3] }) do
      for _, way in ipairs(ways) do
        if not list[index] and way ~= "" and #way + 1 + #ending <= MOST then
          list[index] = way .. " " .. ending
        end
      end
    end

    list[index] = list[index] or body
  end

  return list
end

-- The window

local WIDE, HIGH = 506, 336
local SIDE, ROW, CARD = 168, 19, 72
local window, part, view, person, picked = nil, {}, nil, nil, nil

local function Ago(at)
  local passed = max(0, time() - at)

  return passed < 3600 and format("%d min", max(1, floor(passed / 60))) or passed < DAY and format("%d h", floor(passed / 3600)) or BN.Plural(floor(passed / DAY), "day")
end

local function Build()
  window = UI.Popup("BullNecessitiesPitch", WIDE, HIGH)
  window:SetFrameStrata("DIALOG")
  UI.Drag(window, "pitch")
  UI.Place(window, "pitch", 0, 60)
  UI.Flat(window, 58, 16, -13, 22, "OVERLAY"):SetVertexColor(0.93, 0.68, 0.24)
  part.title = UI.Line(window, "GameFontNormalLarge", 46, -14, WIDE - 90)
  part.known = UI.Line(window, "GameFontHighlightSmall", 16, -39, WIDE - 32)

  local close = UI.Button(window, "", 0, 0, 22, function() window:Hide() end, "quiet", 22)

  UI.Corner(close, -12, -12)
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)

  local side = UI.Box(window, 14, -58, SIDE - 20, #TOPICS * ROW + 4, 0.9, 0.5)

  part.list = UI.List(side, 1, -2, SIDE - 22, #TOPICS, ROW, function(row)
    row.lit = UI.Fill(row, 0.93, 0.68, 0.24, 0.16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 18, -4, SIDE - 44)
    row.dot = UI.Art(row, "Dot", 6, -6, 7, 7, "OVERLAY")
    row.dot:SetVertexColor(0.38, 0.88, 0.44)
  end, function(row, one)
    UI.Show(row.lit, one.topic[1] == picked)
    UI.Show(row.dot, one.points > 0)
    row.name:SetText(one.topic[2])
    row.name:SetTextColor(one.points > 0 and 1 or 0.72, one.points > 0 and 0.9 or 0.68, one.points > 0 and 0.72 or 0.74)
    one.tip = one.line and "\"" .. Plain(one.line.text) .. "\"" or nil
  end, function(one)
    picked = one.topic[1]
    BN.Changed()
  end)
  part.cards = {}

  for index = 1, 3 do
    local card = CreateFrame("Button", nil, window)

    card:SetPoint("TOPLEFT", SIDE, -58 - (index - 1) * (CARD + 5))
    card:SetWidth(WIDE - SIDE - 14)
    card:SetHeight(CARD)
    UI.Fill(card, 0.03, 0.024, 0.045, 0.9)
    UI.Edge(card, 0.5)
    card.text = UI.Label(card, "GameFontHighlightSmall", 9, -7, WIDE - SIDE - 32)

    local lit = card:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(1, 0.85, 0.5, 0.1)
    lit:SetAllPoints()
    card:SetScript("OnClick", function(self)
      if view and self.words then
        view.box:Write(self.words)
        view:Focus()
      end
    end)
    part.cards[index] = card
  end

  UI.Line(window, "GameFontHighlightSmall", 16, -HIGH + 30, 90):SetText("Where to get it")
  part.ends = UI.Drop(window, 108, -HIGH + 34, 134, ENDS, function() return BN.opt.pitchend end, function(value)
    BN.opt.pitchend = value
    BN.Changed()
  end, 20)

  local note = UI.Line(window, "GameFontHighlightSmall", 252, -HIGH + 30, WIDE - 268, "RIGHT")

  note:SetText("A click puts it into your line. You send it.")
  note:SetTextColor(0.66, 0.6, 0.68)
end

function Pitch.Refresh()
  if not window or not window:IsShown() then
    return
  elseif not Pitch.Allowed() or not person or Chat.IsGroup(person) then
    window:Hide()
    return
  end

  local list, class = Pitch.Sort(person), CLASSES[Chat.Class(person) or ""]
  local has, given, torment = BN.Meet.Has(person), Pitch.Given(person), Chat.Torment(person)
  local chosen

  for _, one in ipairs(list) do
    chosen = one.topic[1] == picked and one or chosen
  end

  chosen = chosen or list[1]
  picked = chosen.topic[1]
  part.shown = chosen
  BN.Verbatim(part.title, "A text for " .. person)

  local about = {}

  about[#about + 1] = has and UI.GREEN .. "has it already" .. (type(has) == "string" and ", " .. has or "") .. "|r" or nil
  about[#about + 1] = given and UI.EMBER .. "got one from you " .. Ago(given) .. " ago|r" or nil
  about[#about + 1] = class and class[1] or nil
  about[#about + 1] = torment and "Torment " .. torment or nil
  about[#about + 1] = list[1].line and "\"" .. sub(Plain(list[1].line.text), 1, 60) .. "\"" or "nothing of theirs in your chats yet"
  about = table.concat(about, ", ")
  BN.Verbatim(part.known, gsub(about, "^%l", upper))
  part.list:Set(list, "")

  local texts = Pitch.Texts(person, chosen)

  for index, card in ipairs(part.cards) do
    card.words = texts[index]
    UI.Show(card, texts[index])
    BN.Verbatim(card.text, texts[index] or "")
  end

  part.ends:Refresh()
end

-- in: the chat window with the talk, name: whose talk it is. The same button closes it.
function Pitch.Toggle(name, where)
  if not Pitch.Allowed() or not name or Chat.IsGroup(name) then
    return
  elseif window and window:IsShown() and person == name then
    window:Hide()
    return
  elseif not window then
    Build()
  end

  person, view, picked = name, where, nil
  BN.Meet.Has(name, true)
  window:Show()
  window:Raise()
  Pitch.Refresh()
end

-- another talk is open now
function Pitch.Follow(name)
  if window and window:IsShown() and name ~= person then
    if not name or Chat.IsGroup(name) then
      window:Hide()
    else
      person, picked = name, nil
      BN.Meet.Has(name, true)
    end
  end
end

function Pitch.Parts()
  return window, part
end

-- Who has got one: whatever goes out to a player with the suite's name in it
Chat.OnLine(function(key, line)
  if line.who == "me" and not Chat.IsGroup(key) and Pitch.Allowed() and find(line.text or "", NAME, 1, true) then
    local list, names = Given(), {}

    list[key] = time()

    for name, at in pairs(list) do
      names[#names + 1] = { name, tonumber(at) or 0 }
    end

    sort(names, function(a, b) return a[2] > b[2] end)

    while #names > KEEPS do
      list[remove(names)[1]] = nil
    end
  end
end)

BN.View(Pitch.Refresh)
