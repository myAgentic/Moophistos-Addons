-- The way to Ebonhold's own addon, ProjectEbonhold. Everything about the call board, the Spirit Healer's contracts, Echoes, waystones and
-- the skill tree is read from there while the game runs, so it stays right after a patch. Whatever is missing there makes this addon know
-- less, but never break.

local _, BN = ...

local find, format, gmatch, lower, match, sub = string.find, string.format, string.gmatch, string.lower, string.match, string.sub

-- a part of it, or nil: Part("Callboard", "board")
local function Part(...)
  local at = _G.ProjectEbonhold

  for index = 1, select("#", ...) do
    if type(at) ~= "table" then
      return nil
    end

    at = at[select(index, ...)]
  end

  return at
end

-- calls one of its functions; an error in there is not ours
local function Call(run, ...)
  if type(run) ~= "function" then
    return nil
  end

  local ok, a, b, c = pcall(run, ...)

  if ok then
    return a, b, c
  end
end

BN.Part, BN.Call = Part, Call

-- words that Ebonhold's own windows show, in the language of this client
function BN.Theirs(text)
  local words = Part("L")
  local own = type(words) == "table" and words[text]

  return type(own) == "string" and own ~= "" and own or text
end

function BN.Loaded()
  return type(_G.ProjectEbonhold) == "table"
end

-- does this character own a part of the Toolbelt? nil as long as the server hasn't said
function BN.Owns(what)
  local state = Call(Part("ToolbeltService", "GetState"))

  if type(state) ~= "table" or not state.received or type(state.owned) ~= "table" then
    return nil
  end

  return state.owned[what] and true or false
end

-- a switch in Ebonhold's own options
function BN.Setting(name)
  local options = _G.ProjectEbonholdOptionsService

  return type(options) == "table" and type(options.GetSetting) == "function" and Call(options.GetSetting, options, name) or nil
end

-- the numbers of this run: ashes, rerolls, banishes, freezes
function BN.Run()
  local data = Call(Part("PlayerRunService", "GetCurrentData"))

  return type(data) == "table" and data or {}
end

-- Some things only come with the server's messages, because Ebonhold's addon keeps them to itself. A message is its number, a tab and the text. A
-- long one comes in pieces: the number, "@00AF", "001/003" and a piece, with tabs between them.

local PREFIX = "AAM0x9"
local pieces = {}
local hour, bonus                       -- the dungeons of your account in the last hour, and what the finder still has for you
local level, most                       -- the Torment that the dungeon finder is on, as a tier, and the highest one that it takes from you
local raiding                           -- the raid finder: 0 nothing, 1 you wait for a raid, 2 it has invited you, 3 you're in a raid that it has made
local enteredAt = 0
local bosses                            -- of the dungeon that you're in, as the server says them: { place = its name, cleared, { name, dead }, ... }

local READ = {
  -- "165": you've come into the dungeon with this number. The numbers are those of the dungeon finder.
  ["9"] = function(text)
    BN.entered, enteredAt = tonumber(text), GetTime()
    BN.Changed()
  end,
  -- "10|0|The Violet Hold~3000~1;...|...|1": how many are allowed, and for each one when its place is free again. A 0 at the end: no limit.
  ["1298"] = function(text)
    local most, list, held = match(text, "^(%d+)|[^|]*|([^|]*)|?[^|]*|?(%d*)")

    if not most then
      return
    end

    hour = { most = tonumber(most), free = held == "0", ends = {}, names = {} }

    for name, seconds in gmatch(list, "([^~;|]*)~(%d+)~") do
      hour.ends[#hour.ends + 1] = GetTime() + tonumber(seconds)
      hour.names[#hour.names + 1] = { at = hour.ends[#hour.ends], name = name }
    end

    table.sort(hour.ends)
    table.sort(hour.names, function(a, b) return a.at < b.at end)
    BN.Changed()
  end,
  -- "1|31|31|2|0|5|1|0|...": the tier that the dungeon finder is on, and the highest one that it takes from you. The fifth is 1 when today's first run is done, the eighth when
  -- this week's is.
  ["1250"] = function(text)
    local now, high, day, week = match(text, "^(%d+)|(%d+)|%d+|%d+|(%d)|%d+|%d+|(%d)")

    if day then
      level, most = tonumber(now), tonumber(high)
      bonus = { day = day == "0", week = week == "0" }
      BN.Changed()
    end
  end,
  -- "1|603|11|2|3|9|14|...": the first number says where you are with the raid finder
  ["1259"] = function(text)
    raiding = tonumber(match(text, "^(%d+)")) or raiding
  end,
  -- "OK,11": the finder is on that tier from now on. "FAIL,why". Your own question has the same number, and that's only the tier.
  ["1251"] = function(text)
    local word, rest = match(text, "^(%a+),(.*)$")

    if word == "OK" and tonumber(rest) then
      level = tonumber(rest)
    end

    if word then
      BN.Torment.Told(word == "OK" and level or nil)
      BN.Changed()
    end
  end,
  -- "The Deadmines|0|0|0|0|3|0|0|Rhahk'Zor~1~0;Cookie~1~0;Edwin VanCleef~0~0": the second is 1 in a raid, the fourth when all are dead, and every boss has a 1 when it's
  -- dead, and one more when this week's loot of him is yours. In between is what it pays when all are dead: shards, orbs, a cache. Nothing at all: you're not in a dungeon.
  ["1293"] = function(text)
    local place, raid, cleared, shards, orbs, cache, list = match(text, "^([^|]*)|([^|]*)|[^|]*|([^|]*)|([^|]*)|([^|]*)|([^|]*)|[^|]*|(.*)$")

    bosses = nil

    for name, dead, looted in gmatch(list or "", "([^~;]+)~(%d)~?(%d?)") do
      bosses = bosses or { place = place, raid = raid == "1", cleared = cleared == "1", shards = tonumber(shards), orbs = tonumber(orbs), cache = tonumber(cache) }
      bosses[#bosses + 1] = { name = match(name, "^%s*(.-)%s*$"), dead = dead == "1", looted = looted == "1" }
    end

    BN.HeardBosses()
    BN.Changed()
  end }

-- another part of this addon reads the messages with this number: read(text)
function BN.Hear(number, read)
  READ[number] = read
end

BN.On("CHAT_MSG_ADDON", function(prefix, text)
  local number, rest = match(prefix == PREFIX and text or "", "^(%d+)\t(.*)$")
  local read = number and READ[number]

  if not read then
    return
  end

  local key, index, all, piece = match(rest, "^@(%x+)\t(%x+)/(%x+)\t(.*)$")

  if key then
    local one = pieces[number]

    if not one or one.key ~= key then
      one = { key = key }
      pieces[number] = one
    end

    one[tonumber(index, 16)] = piece
    all = tonumber(all, 16)

    for part = 1, all do
      if not one[part] then
        return
      end
    end

    rest, pieces[number] = table.concat(one, "", 1, all), nil
  end

  read(rest)
end)

-- The server says it again after every loading screen. The number of the dungeon can come a moment before it's over.
BN.On("PLAYER_ENTERING_WORLD", function()
  bosses = nil

  if not IsInInstance() or GetTime() - enteredAt > 5 then
    BN.entered = nil
  end
end)

-- the server's name of the dungeon that you're in, always in English, and its list of the bosses. nil when it hasn't said anything.
function BN.BossList()
  if IsInInstance() and bosses then
    return bosses.place, bosses
  end
end

-- The Violet Hold only lets two of its six prisoners out in each run, and Cyanigosa comes at the end. The server lists all six, has them all as dead when it's over, and leaves her
-- out. So here it's who really came out: the fight log and whoever is fighting near you say it, and until then the place of a prisoner has no name.
local HOLD = "violethold"
local LAST = 31134
local PRISONERS = { [29315] = "Erekem", [29313] = "Ichoron", [29312] = "Lavanthor", [29316] = "Moragg", [29266] = "Xevozz", [29314] = "Zuramat the Obliterator", [LAST] = "Cyanigosa" }
local UNKNOWN = { "First prisoner", "Second prisoner" }
local NEAR = { "target", "focus", "boss1", "boss2", "boss3", "boss4", "party1target", "party2target", "party3target", "party4target" }
local arrived = true                    -- nothing has been heard since the last loading screen

-- this run, also after a /reload: out = those that came out, in their order, dead = name -> true, over = it was done already when you came in
local function Run()
  local run = BN.Under(BN.me, "violet")

  run.out, run.dead = run.out or {}, run.dead or {}

  return run
end

local function Held()
  return BN.me and bosses and IsInInstance() and BN.Plain(bosses.place) == HOLD
end

-- the number is the same in every language, the name only counts where there's none
local function Prisoner(guid, name)
  local one = type(guid) == "string" and match(guid, "^0[xX]F1[35]") and PRISONERS[tonumber(sub(guid, 9, 12), 16)]

  for _, other in pairs(not one and name and PRISONERS or {}) do
    one = one or other == name and other
  end

  return one or nil
end

local function Out(run, name)
  for _, one in ipairs(run.out) do
    if one == name then
      return
    end
  end

  if name ~= PRISONERS[LAST] then
    run.out[#run.out + 1] = name
  end
end

-- the server has said something new about the Violet Hold
function BN.HeardBosses()
  if not Held() then
    return
  end

  local run, dead = Run(), {}

  for _, boss in ipairs(bosses) do
    if boss.dead and boss.name ~= PRISONERS[LAST] then
      dead[#dead + 1] = boss.name
    end
  end

  -- you come in and nobody is dead: a new run
  if arrived and not dead[1] then
    run.out, run.dead, run.over = {}, {}, nil
  elseif arrived then
    run.over = bosses.cleared or nil
  end

  arrived = false

  -- one or two are those that really died, more than that says nothing
  for _, name in ipairs(#dead <= #UNKNOWN and dead or {}) do
    Out(run, name)
    run.dead[name] = true
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  arrived = true
end)

BN.Log(function(_, _, _, _, _, guid, name)
  local one = Held() and Prisoner(guid, name)

  if one then
    local run = Run()

    Out(run, one)
    run.dead[one] = true
    BN.Changed()
  end
end, "UNIT_DIED", "PARTY_KILL")

-- The bosses as they're shown and counted: the server's own list, and in the Violet Hold those of this run. unknown: nobody knows yet who it will be.
function BN.BossRows()
  local place, list = BN.BossList()

  if not Held() then
    return place, list
  end

  local run, rows, dead, last = Run(), { place = list.place, raid = list.raid, cleared = list.cleared, shards = list.shards, orbs = list.orbs, cache = list.cache }, 0, nil

  -- they can be seen in their cells, too, so only one that fights is out
  for _, unit in ipairs(NEAR) do
    local one = UnitExists(unit) and UnitAffectingCombat(unit) and Prisoner(UnitGUID(unit), UnitName(unit))

    if one then
      Out(run, one)
    end
  end

  for _, boss in ipairs(list) do
    if boss.name == PRISONERS[LAST] then
      last = boss.dead
    else
      dead = dead + (boss.dead and 1 or 0)
    end
  end

  for _, name in ipairs(run.out) do
    rows[#rows + 1] = { name = name, dead = run.over or run.dead[name] or false }
  end

  -- when you've come in late, only the server knows how many it were
  local late = #rows == 0

  for index = #rows + 1, #UNKNOWN do
    rows[index] = { name = UNKNOWN[index], unknown = true, dead = run.over or late and index <= dead or false }
  end

  rows[#rows + 1] = { name = PRISONERS[LAST], dead = last or run.over or run.dead[PRISONERS[LAST]] or false }

  return place, rows
end

-- Is this name in a text as words of its own? "Ick" isn't in "a quick one".
function BN.Names(text, name)
  local first, last = nil, 0

  text, name = lower(text), lower(name)

  while name ~= "" do
    first, last = find(text, name, last + 1, true)

    if not first then
      return false
    elseif not find(sub(text, first - 1, first - 1), "%a") and not find(sub(text, last + 1, last + 1), "%a") then
      return true
    end
  end

  return false
end

-- Some contracts only name a boss, "Wanted: Loken". Is he one of those that the server names where you are?
function BN.WantsBoss(one)
  local text, own, _, list = format("%s %s", one.title or "", one.objectives or ""), (BN.InDungeon() or {}).bosses, BN.BossList()

  for _, boss in ipairs(list or {}) do
    if (not own or own[BN.Plain(boss.name)]) and BN.Names(text, boss.name) then
      return true
    end
  end

  return false
end

-- How it stands with the bosses: { dead, all, cleared, left = the names of those that are alive }, or nil. For a part of a dungeon only its own
-- count, if the server names all of them. about: what it's asked for, or else the one that you're in.
function BN.Bosses(about)
  local _, list = BN.BossRows()

  if not list then
    return nil
  end

  about = about or BN.InDungeon()

  local count = { dead = 0, all = 0, left = {} }

  -- the server only names those of another part: then nobody knows how it stands with the ones of this
  local foreign = about and about.whole and about.bosses and (about.wing or 0) > 0

  for _, boss in ipairs(foreign and list or {}) do
    foreign = foreign and not about.bosses[BN.Plain(boss.name)] and BN.WingIn(boss.name, about.whole) ~= nil
  end

  if foreign and list[1] then
    return nil
  end

  for _, own in ipairs({ about and about.bosses or false, false }) do
    for _, boss in ipairs(count.all == 0 and list or {}) do
      if not own or own[BN.Plain(boss.name)] then
        count.all = count.all + 1

        if boss.dead then
          count.dead = count.dead + 1
        else
          count.left[#count.left + 1] = boss.unknown and BN.Tongue(boss.name) or boss.name
        end
      end
    end
  end

  -- all done, the server says: then nobody is waited for, even if nobody saw the last one die
  count.cleared = list.cleared or #count.left == 0
  count.left = count.cleared and {} or count.left

  return count
end

local MOST = 36                         -- so many letters fit

-- "High Inquisitor Whitemane" is Whitemane, and "Mutanus the Devourer" is Mutanus. "Shade of Eranikus" stays.
local function Brief(name)
  if find(name, " of ", 1, true) or find(name, "^The ") or name == BN.Tongue(UNKNOWN[1]) or name == BN.Tongue(UNKNOWN[2]) then
    return name
  end

  return match(name, "^(.-) the ") or match(name, "([^ ]+)$") or name
end

-- "A, B and C"
local function Join(left, short)
  local list = {}

  for index, name in ipairs(left) do
    list[index] = short and Brief(name) or name
  end

  return #list > 1 and table.concat(list, ", ", 1, #list - 1) .. BN.Tongue(" and ") .. list[#list] or list[1]
end

-- "Captain Greenskin and Edwin VanCleef", or with many "Sneed, Gilnid and 3 more"
function BN.BossesLeft(about)
  local count = BN.Bosses(about)
  local left = count and count.left or {}

  if #left < 2 then
    return left[1]
  end

  local all, brief = Join(left), Join(left, true)

  if #left <= 3 and #all <= MOST then
    return all
  elseif #left <= 3 and #brief <= MOST then
    return brief
  end

  local two = format("%s, %s and %d more", left[1], left[2], #left - 2)

  return #left > 2 and #two <= MOST and two or #left > 2 and format("%s, %s and %d more", Brief(left[1]), Brief(left[2]), #left - 2) or brief
end

-- How many dungeons your account has done in the last hour, in how many seconds the next one is free (nil when there's one now), and how many are
-- allowed. nil as long as the server hasn't said it.
function BN.DungeonHour()
  if not hour then
    return nil
  end

  local count, first = 0, nil

  for _, ends in ipairs(hour.ends) do
    if ends > GetTime() then
      count, first = count + 1, first or ends
    end
  end

  return count, not hour.free and count >= hour.most and first and first - GetTime() or nil, hour.most
end

-- the same one by one: { name, left = seconds until its place is free again }, the next one first. nil as long as the server hasn't said it.
function BN.DungeonPlaces()
  local list = hour and {}

  for _, one in ipairs(hour and hour.names or {}) do
    if one.at > GetTime() then
      list[#list + 1] = { name = one.name, left = one.at - GetTime() }
    end
  end

  return list
end

function BN.AskDungeonHour()
  if RequestRaidInfo then
    RequestRaidInfo()
  end
end

-- the tier that the dungeon finder is on, 1 is Normal, and the highest one that it takes from you. nil when it isn't known.
function BN.FinderLevel()
  return level, most
end

function BN.RaidQueue()
  return raiding
end

-- what the first run with the finder still brings at level 80: ten times the orbs today, and a cache this week, and whether it's known at all.
function BN.FinderBonus()
  return bonus ~= nil and bonus.day, bonus ~= nil and bonus.week, bonus ~= nil
end

-- The other addon that many players have can do some of this by itself, too: its folder, whether it does that right now, and its own way to switch
-- it off. The first only asks, the second only happens after your click.
local RIVALS = {
  board = { BN.OTHER .. "-AutoCallboard", function()
    local state = _G.AutoCallboardRuntime.state

    return state.autoClaim or state.autoCurrentZoneQuest or state.autoCurrentInstanceQuest
  end },
  echoes = { BN.OTHER .. "-EbonBuilds", function() return _G.EbonBuilds.Settings.AutomationOn() end, function() _G.EbonBuilds.Settings.SetAutomation(false) end },
  -- it decides about the Echo out of your memory even while it doesn't take any others
  memory = { BN.OTHER .. "-EbonBuilds", function() return _G.EbonBuilds.Settings.SouvenirsOn() end, function() _G.EbonBuilds.Settings.SetSouvenirs(false) end },
  tree = { BN.OTHER .. "-SkilltreeAutoload", function() return _G.SkillTreeAutoLoad.Data.IsAutoAdd() end, function() _G.SkillTreeAutoLoad.Data.SetAutoAdd(false) end },
}

-- Other addons that pick Echoes, with their own folder. on = does it do that right now? nil when it doesn't say. where = where its switch is. Nothing in them is ever changed from here.
local PICKERS = {
  { name = "Nexus", on = function()
    local auto = _G.Nexus.AutomationRuntime

    -- an older one keeps it to itself
    if type(auto) ~= "table" or type(auto.AutoEnabled) ~= "function" then
      return nil
    end

    return auto.AutoEnabled() and true or false
  end, where = "/nexus auto switches it off there." },
  { name = "EchoPicker", on = function() return nil end, where = "Its switch is in its own window." },
  -- it keeps its functions to itself, but what it has saved for this character says whether its build in use picks. While it only learns from your picks, it takes none.
  { name = "EbonBuilds", on = function()
    local saved = _G.EbonBuildsCharDB
    local runs = type(saved) == "table" and saved.buildRuntime

    if type(runs) ~= "table" then
      return nil
    elseif saved.activeBuildId == nil then
      return false
    end

    local run = runs[saved.activeBuildId]

    if type(run) ~= "table" or type(run.automationEnabled) ~= "boolean" then
      return nil
    end

    return run.automationEnabled and run.manualTrainingEnabled ~= true
  end, where = "Its switch is the Autopilot button on its build." },
}

-- What you've said about one that doesn't tell: "mine" = it only watches there, "theirs" = it takes them, and this addon doesn't
local function Said()
  return BN.Under(BN.me, "pickers")
end

local told = {}                         -- its name -> true: you've said that it's this addon's job, and it only has to be switched off over there. No need to ask again.

-- the one that picks Echoes by itself, as far as anybody can know: its entry, and true as the second one when that's only a question yet
local function Picking()
  for _, one in ipairs(PICKERS) do
    if IsAddOnLoaded(one.name) then
      local ok, on = pcall(one.on)

      if not ok then
        on = nil
      end

      if on or on == nil and Said()[one.name] ~= "mine" then
        return one, on == nil and Said()[one.name] == nil
      end
    end
  end
end

-- you want this addon to take them again, so it asks once more about the others
function BN.PickAgain()
  for _, one in ipairs(PICKERS) do
    told[one.name] = nil

    if Said()[one.name] == "theirs" then
      Said()[one.name] = nil
    end
  end
end

-- does it do the same by itself right now? It can be switched on and off while the game runs, so this looks every time.
function BN.Rival(what)
  if what == "echoes" and Picking() then
    return true
  end

  if type(_G[BN.OTHER]) ~= "table" or not IsAddOnLoaded(RIVALS[what][1]) then
    return false
  end

  local ok, on = pcall(RIVALS[what][2])

  return ok and on and true or false
end

-- why no orbs go as long as another one picks
function BN.RivalWhy()
  local one, open = Picking()

  if not one then
    return "Another addon takes Echoes by itself. Switch that off first, or both of us use up your orbs."
  elseif open then
    return BN.Speak("%s is on, too, and it doesn't say whether it picks by itself. Answer the pointer's question first: who takes your Echoes?", one.name)
  end

  return BN.Speak("%s takes your Echoes, and two at once would use up each other's orbs.", one.name) .. " " .. BN.Tongue(Said()[one.name] == "theirs" and "To change that, click \"Takes them\" in the Echo picker, /bull picker." or one.where)
end

-- is there one that only you can say something about?
function BN.RivalOpen()
  return select(2, Picking()) or false
end

-- The question who picks. It never comes in a fight, and until there's an answer this addon only says which card is best. off = what "the other one" does here.
local function Who(one, open, off)
  return { title = "Who takes your Echoes?", line = BN.Speak("%s is on, too, and one is enough.", one.name), sign = "Head", button = { "Bull Necessities", function()
    if open then
      Said()[one.name] = "mine"
    end

    told[one.name] = true
    BN.Say(open and BN.Speak("Alright, I do it. Make sure that %s doesn't pick by itself.", one.name) .. " " .. BN.Tongue(one.where) or BN.Speak("I begin as soon as %s has stopped.", one.name) .. " " .. BN.Tongue(one.where))
    BN.Changed()
  end, "Nothing is changed in the other addon. The chat says where its switch is." }, other = { one.name, function()
    if open then
      Said()[one.name] = "theirs"
    end

    off()
    BN.Changed()
  end, "It goes on, and I don't take any. I still say which card is best." } }
end

-- The same question in the middle of the screen, for whoever has hidden the pointer. True when it's one of these addons and the question is there.
function BN.RivalAsk(off)
  local one, open = Picking()
  local view = one and BN.RivalView("echoes", nil, off)

  if view then
    BN.UI.Ask({ false, view.title }, view.line .. " " .. BN.Tongue(view.button[3]), view.button[1], view.button[2], view.other[1], false, view.other[2])
  end

  return view ~= nil
end

-- is it one of those?
function BN.RivalPicks()
  return Picking() ~= nil
end

-- Two at once would use up each other's rerolls and ashes. So as long as both are on the pointer asks which one stays, and this addon waits.
-- does: "takes Echoes", off = what "Leave it on" does here
function BN.RivalView(what, does, off)
  if not BN.Rival(what) then
    return nil
  end

  local one, open

  if what == "echoes" then
    one, open = Picking()
  end

  if one then
    return not UnitAffectingCombat("player") and (open or Said()[one.name] ~= "theirs") and not told[one.name] and Who(one, open, off) or nil
  end

  return { title = format("Another addon %s, too", does), line = "two at once get in each other's way", sign = "Head", button = { "Switch it off", function()
    pcall(RIVALS[what][3])
    BN.Say(BN.Rival(what) and "I couldn't switch it off. The other addon's own window has the switch." or "It's off in the other addon, and I do it now. Its own window has the switch.")
    BN.Changed()
  end, "Switches it off in the other addon, for this character. Then I do it." }, other = { "Leave it on", function()
    off()
    BN.Changed()
  end, "The other addon goes on, and I leave it alone." } }
end
