-- Asking a player: what somebody who plays right now has. An addon can't look into the game of others, so the player's own one is asked first: whoever has
-- Bull Necessities by Moophisto, too, tells everything, talents as well. Of all others the game's Inspect only shows the gear, with its enchants, gems and
-- affixes, and on Ebonhold no talents. Echo builds, talents and glyphs of them may be known from what they've told, see Heard.lua. And what's left can be seen in a fight: the skills
-- that they press, and the Echoes and talents that go off.
--
-- Without a click it also looks at the gear of players of your class at level 80 who are in your group or under your mouse. What many of them wear is what the
-- tab Gear recommends.

local _, BN = ...

local floor, max, min = math.floor, math.max, math.min
local format, lower, match = string.format, string.lower, string.match

local ASK = 32                          -- seconds until nobody expects an answer of the other addon any more
local LOOK = 2.5                        -- seconds until the gear has to be there after a look
local EVERY = 6                         -- seconds between two looks without a click
local AGAIN = 86400                     -- until the same one is looked at again
local KEPT, OLD = 60, 45 * 86400        -- players of a class whose gear is kept, and for how long
local WATCH = 900                       -- seconds that the fights of the one you've asked for are watched
local FULL = 80
local ENDING = 10000                    -- affixes have numbers from here up

local Live = {}

BN.Live = Live

local LOST = 8                          -- seconds without an answer of somebody who has this addon
local now                               -- the one you've asked for, see Live.Ask
local Cast                              -- reads the combat log while there's one, see below
local look                              -- whose gear is on its way: { unit, name, class, level, at, quiet }
local lookedAt = -99

local function Store(class)
  local seen = BN.Under(BN.db, "seen")

  return BN.Under(seen, class)
end

local function Clean(name)
  name = strtrim(name or "")
  name = match(name, "^([^%s%-%d%p]+)") or ""

  return name ~= "" and name:sub(1, 1):upper() .. lower(name:sub(2)) or nil
end

-- the unit that this player is for the game right now, or nil when he isn't near
local function UnitOf(name)
  local units = { "target", "mouseover", "focus" }

  for index = 1, 4 do
    units[#units + 1] = "party" .. index
  end

  for index = 1, GetNumRaidMembers() or 0 do
    units[#units + 1] = "raid" .. index
  end

  for _, unit in ipairs(units) do
    if UnitExists(unit) and UnitIsPlayer(unit) and lower((UnitName(unit)) or "") == lower(name) then
      return unit
    end
  end
end

-- the gear of somebody who has been inspected: slot -> { item, enchant, gems... }, its level, the affixes on it, and slot -> affix, where the same one can be in several places
local function Read(unit)
  local gear, affixes, seen, spots = {}, {}, {}, {}
  local sum, count = 0, 0
  local data = BN.Part("AffixDatabase", "byEnchant")

  for _, place in ipairs(BN.Gear.PLACES) do
    local link = GetInventoryItemLink(unit, place[1])
    local numbers = BN.Gear.Parts(link)

    if link and (numbers[1] or 0) > 0 then
      local level = select(4, GetItemInfo(link))
      local one = { numbers[1], numbers[2] or 0 }

      for index = 1, 3 do
        local _, gem = GetItemGem(link, index)

        one[index + 2] = gem and tonumber(match(gem, "item:(%d+)")) or 0
      end

      gear[place[1]] = one
      sum, count = sum + (level or 0), count + (level and 1 or 0)

      local affix = (numbers[7] or 0) >= ENDING and type(data) == "table" and data[numbers[7]]

      if type(affix) == "table" and affix.familyId then
        affixes[#affixes + 1] = not seen[affix.familyId] and affix.familyId or nil
        seen[affix.familyId], spots[place[1]] = true, affix.familyId
      end
    end
  end

  return BN.Gear.Mend(gear), count > 0 and floor(sum / count + 0.5) or 0, affixes, next(spots) and spots or nil
end

-- What's kept of somebody: { at, gear, affixes, level of the gear, where the affixes are }
local function Keep(name, class, gear, affixes, level, spots)
  local store, names = Store(class), {}
  local codes = {}

  for index, family in ipairs(affixes) do
    codes[index] = BN.Pack(family)
  end

  store[name] = { time(), BN.Gear.Write(gear), table.concat(codes, "."), level, BN.WriteSpots(affixes, spots) }

  for one, kept in pairs(store) do
    if type(kept) ~= "table" or time() - (tonumber(kept[1]) or 0) > OLD then
      store[one] = nil
    else
      names[#names + 1] = { one, tonumber(kept[1]) }
    end
  end

  table.sort(names, function(a, b) return a[2] > b[2] end)

  for index = KEPT + 1, #names do
    store[names[index][1]] = nil
  end
end

-- everybody of a class whose gear has been seen: { { by, at, gear, affixes, level, spots }, ... }
local read = {}                         -- the text -> what's in it

function Live.Seen(class)
  local list = {}

  for name, kept in pairs(BN.db and BN.opt and Store(class) or {}) do
    if type(kept) == "table" and type(kept[2]) == "string" then
      local key = kept[2] .. "/" .. tostring(kept[3]) .. "/" .. tostring(kept[5])
      local one = read[key]

      if not one then
        one = { gear = BN.Gear.Read(kept[2]), affixes = {} }

        for code in string.gmatch(tostring(kept[3] or ""), "%w+") do
          one.affixes[#one.affixes + 1] = BN.Unpack(code)
        end

        one.spots = BN.ReadSpots(one.affixes, kept[5])
        read[key] = one
      end

      list[#list + 1] = one.gear and { by = name, at = tonumber(kept[1]) or 0, gear = one.gear, affixes = one.affixes, spots = one.spots, level = tonumber(kept[4]) or 0 } or nil
    end
  end

  table.sort(list, function(a, b) return a.by < b.by end)

  return list
end

-- one of them by name, or nil
function Live.Of(name, class)
  for _, one in ipairs(Live.Seen(class)) do
    if lower(one.by) == lower(name) then
      return one
    end
  end
end

-- What share of the players of a class has an affix, from their setups and from what has been seen: family -> 0 to 1, and how many players that are
function Live.Affixes(class)
  local counts, all, have = {}, 0, {}

  local function Add(name, affixes)
    if not have[name] and affixes[1] then
      have[name], all = true, all + 1

      for _, family in ipairs(affixes) do
        counts[family] = (counts[family] or 0) + 1
      end
    end
  end

  for _, setup in ipairs(BN.Setups.List(class)) do
    Add(setup.by, setup.build.affixes)
  end

  for _, one in ipairs(Live.Seen(class)) do
    Add(one.by, one.affixes)
  end

  for family, count in pairs(counts) do
    counts[family] = count / all
  end

  return counts, all
end

-- Looking at the gear

-- you look at somebody yourself, and that window wants its answers alone
local function Busy()
  return _G.InspectFrame ~= nil and _G.InspectFrame:IsShown() and true or false
end

-- The game's own window for that.
-- The game only knows the gear of the player who has been asked for last. Somebody else gets asked for as soon as you point at him (Ebonhold's own line with the gear score in the tooltip does that), and then the
-- window still has its pictures, but no tooltips and an item level of 0. So as long as it's open, its player is asked for again right after.
local waiting = false

local function Watched()
  local unit = Busy() and _G.InspectFrame.unit

  return unit and UnitExists(unit) and not UnitIsUnit(unit, "player") and unit or nil
end

local function Again()
  local unit = Watched()

  waiting = false

  if not unit or not CanInspect(unit) then
    return
  end

  for slot = 1, 19 do
    if GetInventoryItemLink(unit, slot) then
      return
    end
  end

  NotifyInspect(unit)
end

local function Lost(unit)
  local watched = not waiting and Watched()

  if watched and not (unit and UnitIsUnit(unit, watched)) then
    waiting = true
    BN.After(0.3, Again)
  end
end

hooksecurefunc("NotifyInspect", Lost)
hooksecurefunc("ClearInspectPlayer", function() Lost() end)

local function CanLook(unit)
  return unit and UnitExists(unit) and UnitIsPlayer(unit) and not UnitIsUnit(unit, "player") and CanInspect(unit) and CheckInteractDistance(unit, 1) and not Busy() and true or false
end

local function Look(unit, quiet)
  local _, class = UnitClass(unit)

  look = { unit = unit, name = UnitName(unit), class = class, level = UnitLevel(unit), at = GetTime(), quiet = quiet }
  lookedAt = GetTime()
  NotifyInspect(unit)
end

local function Looked()
  local one = look

  look = nil

  -- somebody else may be there by now
  if not UnitExists(one.unit) or UnitName(one.unit) ~= one.name then
    return
  end

  local gear, level, affixes, spots = Read(one.unit)

  if gear and one.level == FULL then
    Keep(one.name, one.class, gear, affixes, level, spots)
  end

  if now and now.name == one.name then
    now.gear, now.level, now.affixes, now.spots = gear, level, affixes, spots
    BN.Changed()
  end

  if not Busy() then
    ClearInspectPlayer()
  end
end

BN.On("INSPECT_TALENT_READY", function()
  if look then
    BN.After(0.3, function()
      if look then
        Looked()
      end
    end)
  end
end)

-- without a click: somebody of your class at level 80 who hasn't been seen today
local function Quiet(unit)
  if not BN.ready or look or GetTime() - lookedAt < EVERY or UnitAffectingCombat("player") or UnitLevel(unit) ~= FULL or select(2, UnitClass(unit)) ~= BN.class then
    return
  end

  local kept = Store(BN.class)[UnitName(unit) or ""]

  if (type(kept) ~= "table" or time() - (tonumber(kept[1]) or 0) > AGAIN) and CanLook(unit) then
    Look(unit, true)
  end
end

BN.On("UPDATE_MOUSEOVER_UNIT", function() Quiet("mouseover") end)
BN.On("PLAYER_TARGET_CHANGED", function() Quiet("target") end)

-- Asking

-- Asks for everything that a player has. what: a name, or nil for your target. Returns false and why when that doesn't work.
-- The answer comes into Live.Now(): { name, class, level = the gear's, char = his level, at, state = "asking", "all" (his addon has told everything), "none" (he has it,
-- but doesn't tell), "silent" (no answer), "far" (a whisper doesn't get there, so the hidden channel is asked, see Far.lua), "old" (he can't be reached, and it's what he has told before) or "gone" (nobody
-- knows anything), told = when that was, setup, gear, affixes, near = could his gear be looked at?, casts, echoes, talents = what has been seen in fights, theirs = his Echo builds that are known }
function Live.Ask(what)
  local name, unit = what and Clean(what), nil

  if what and not name then
    return false, "That isn't the name of a player."
  elseif not name then
    if not UnitExists("target") or not UnitIsPlayer("target") then
      return false, "Target a player first, or type a name."
    end

    name = UnitName("target")
  end

  if lower(name) == lower(BN.name) then
    return false, "That's you."
  end

  unit = UnitOf(name)
  name = unit and UnitName(unit) or name
  now = { name = name, class = unit and select(2, UnitClass(unit)) or nil, char = unit and UnitLevel(unit) or nil, at = GetTime(), state = "asking", near = false, casts = { {}, {} }, echoes = {},
    talents = {}, count = 0 }
  BN.LogOff(Cast)
  BN.Log(Cast)

  local one = now

  if CanLook(unit) then
    one.near = true
    Look(unit)
  end

  local function Take(code, state, at)
    local setup = code and BN.Setups.Read(code)

    one.state, one.setup, one.told = setup and state or state ~= "all" and state ~= "old" and state or "silent", setup, setup and at or nil

    if setup then
      one.class, one.char, one.level = setup.build.class, setup.char, setup.level
      setup.by, setup.at = name, at
    end

    if one == now then
      BN.Changed()
    end
  end

  local done, far = false, false

  -- the other way, see Far.lua
  local function Around()
    if done or far then
      return
    end

    far = true
    Take(nil, "far")
    BN.Beyond.Ask(name, function(told, at, by)
      if done then
        return
      end

      done = true

      if told then
        Take(told, by and lower(by) == lower(name) and "all" or "old", at)
      else
        local before, last = BN.Setups.Told(name)

        Take(before, before and "old" or "gone", last)
      end
    end)
  end

  BN.Share.GetSetup(name, function(code, why)
    if done then
      return
    elseif code then
      done = true
      Take(code, "all", time())
      one.whole = one.setup and BN.Setups.Keep(name, one.class, time(), code)
    elseif why == "gone" or why == "busy" then
      Around()
    elseif why or not far then
      done = true
      Take(nil, why or "silent")
    end
  end)
  -- a whisper may also get lost without a word from the server
  BN.After(LOST, function()
    if not BN.Share.Coming(name) and type(_G.MooHerd) == "table" and MooHerd.Uses and MooHerd:Uses("B", name) then
      Around()
    end
  end)
  BN.Changed()

  return true
end

-- his Echo builds that are known, by name
local function Theirs(name, class)
  local list = {}

  for _, build in ipairs(BN.Api.Ready() and (BN.Api.Builds(class)) or {}) do
    if lower(build.by) == lower(name) then
      list[#list + 1] = build
    end
  end

  return list
end

function Live.Now()
  if now then
    -- it may only be said, or be readable, while the window is open
    now.said = BN.Heard.Of(now.name, now.class)
    now.class = now.class or now.said and now.said.class
  end

  if now and now.class and not now.theirs then
    now.theirs = Theirs(now.name, now.class)
  end

  return now
end

function Live.Forget()
  now = nil
  BN.LogOff(Cast)
end

-- names of Echoes and talents, so that they can be known when they go off
local names, namesFor

local function Names(class)
  if namesFor ~= class then
    names, namesFor = { echoes = {}, talents = {} }, class

    for _, echo in ipairs(BN.Echoes.All(class).list) do
      names.echoes[lower(echo.name)] = echo.group
    end

    for _, tree in pairs(BN.Talents.TreesOf(class)) do
      for _, talent in ipairs(type(tree) == "table" and tree or {}) do
        if type(talent) == "table" and talent.name then
          names.talents[lower(talent.name)] = talent.name
        end
      end
    end
  end

  return names
end

-- What the one does that you've asked for. Only while he's looked at.
function Cast(_, event, _, who, _, _, _, _, spell, name)
  if not now or who ~= now.name or type(name) ~= "string" or not match(event, "^SPELL_") then
    return
  end

  local known = now.class and Names(now.class) or nil
  local group = known and known.echoes[lower(name)]

  if group then
    now.count = now.count + (now.echoes[group] and 0 or 1)
    now.echoes[group] = true
  elseif known and known.talents[lower(name)] then
    now.talents[known.talents[lower(name)]] = true
  end

  -- one with a cast time says when it starts, all others when they're done
  if (event == "SPELL_CAST_SUCCESS" or event == "SPELL_CAST_START") and tonumber(spell) and not group then
    local boss = UnitClassification("target") == "worldboss" or UnitLevel("target") == -1
    local casts = now.casts[boss and 1 or 2]

    casts[spell] = (casts[spell] or 0) + 1
  end
end

local function Casts(from)
  local list = {}

  for spell, count in pairs(from) do
    list[#list + 1] = { spell, count }
  end

  table.sort(list, function(a, b)
    if a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  return list[1] and list or nil
end

-- What's known of somebody as a build, and what goes with it: { boss, mobs, by } like in a setup. nil when there's nothing.
local function BuildOf(one)
  if not one or not one.class then
    return nil
  elseif one.setup then
    return BN.Mend(BN.Copy(one.setup.build)), one.setup
  end

  local build = { name = one.name, class = one.class, goal = "farm", echoes = {}, never = {}, affixes = {}, stats = {}, by = one.name, gear = one.gear, talents = one.said and one.said.talents,
    glyphs = one.said and one.said.glyphs }
  local theirs = one.theirs and one.theirs[1]

  local have = {}

  for _, echo in ipairs(theirs and theirs.echoes or {}) do
    local group = BN.Echoes.Group(echo[1])

    if group then
      build.echoes[#build.echoes + 1], have[group] = { g = group, n = echo[2] or 0, q = 0 }, true
    end
  end

  for group in pairs(one.echoes) do
    build.echoes[#build.echoes + 1] = not have[group] and { g = group, n = 0, q = 0 } or nil
  end

  for index, family in ipairs(one.affixes or {}) do
    build.affixes[index] = family
  end

  build.spots = one.spots and BN.Copy(one.spots)

  local real = { boss = Casts(one.casts[1]), mobs = Casts(one.casts[2]), by = one.name }

  if not build.gear and not build.echoes[1] and not real.boss and not real.mobs and not one.said then
    return nil
  end

  local talents = {}

  for name in pairs(one.talents) do
    talents[#talents + 1] = name
  end

  table.sort(talents)
  build.note = format("Seen from outside, so it isn't complete.%s", one.said and format(" Known of this player: %s.", BN.Heard.Words(one.said)) or talents[1] and
    " Talents seen in fights: " .. table.concat(talents, ", ", 1, min(8, #talents)) .. "." or "")

  return BN.Mend(build), real
end

-- the same for the one that you've asked for
function Live.Build()
  return BuildOf(Live.Now())
end

-- Everything that's known of somebody without asking him: his setup, his Echo builds, the talents and glyphs that he has told, the gear that somebody has seen. Returns the build, what goes with it,
-- and { setup, at, said, seen } for the words around it. nil when nobody knows anything.
function Live.Known(name, class)
  if not name or not class then
    return nil
  end

  local setup, said, seen = BN.Setups.Of(name, class), BN.Heard.Of(name, class), Live.Of(name, class)
  local one = { name = name, class = class, setup = setup, said = said, theirs = Theirs(name, class), casts = { {}, {} }, echoes = {}, talents = {}, gear = seen and seen.gear, affixes = seen and
    seen.affixes, spots = seen and seen.spots }
  local build, real = BuildOf(one)

  return build, real, build and { setup = setup, at = setup and setup.at or seen and seen.at or nil, said = said, seen = seen, theirs = one.theirs[1] } or nil
end

BN.Start(function()
  BN.Every(0.5, function()
    if look and GetTime() - look.at > LOOK then
      Looked()
    end

    if now and GetTime() - now.at > WATCH then
      Live.Forget()
    end
  end)

  -- your group, one after the other
  BN.Every(EVERY, function()
    local raid = GetNumRaidMembers() or 0

    for index = 1, raid > 0 and raid or GetNumPartyMembers() or 0 do
      Quiet((raid > 0 and "raid" or "party") .. index)
    end
  end)
end)

-- The window

local UI, window

local WORDS = {
  asking = "Asking %s's addon. That takes up to half a minute...",
  all = "%s has Bull Necessities by Moophisto, too, and shares everything.",
  none = "%s has Bull Necessities by Moophisto, but doesn't share.",
  silent = "%s doesn't answer. Everything only comes from players who have Bull Necessities by Moophisto, too.",
  far = "A whisper from here doesn't reach %s. Asking through the hidden channel now, that takes up to half a minute...",
  old = "%s can't be reached right now. This is what this player's addon has told %s.",
  gone = "%s can't be reached right now, not even through the hidden channel.",
}

local function Ago(at)
  local seconds = at and max(0, time() - at) or 0

  return seconds < 3600 and BN.Speak("%d min ago", max(1, seconds / 60)) or seconds < 86400 and BN.Speak("%d h ago", seconds / 3600) or BN.Speak("%d days ago", seconds / 86400)
end

-- what this player has told before: "Known so far: 2 Echo builds, talents 0/13/58 and glyphs. "
local function Known(one)
  local builds = one.theirs and one.theirs[1] and BN.Plural(#one.theirs, "Echo build")
  local said = one.said and BN.Heard.Words(one.said)

  return builds and said and format("Known so far: %s, %s. ", builds, said) or (builds or said) and format("Known so far: %s. ", builds or said) or ""
end

local function Refresh()
  if not window or not window:IsShown() then
    return
  end

  local one = Live.Now()
  local build = one and Live.Build()

  window.lines[1]:SetText(one and BN.Speak(WORDS[one.state], one.name, one.told and Ago(one.told) or "") or
    "Type a name, or target a player. Their own addon is asked for everything: Echoes, talents, glyphs, affixes, gear, stats and skills.")
  window.lines[2]:SetText(not one and "" or one.setup and format("Level %d%s, Torment %d, prestige %d, gear level %d. %s, %s.", one.setup.char, one.class and " " .. BN.CLASSES[one.class] or "",
    one.setup.torment, one.setup.prestige, one.setup.level, BN.Plural(#one.setup.build.echoes, "Echo", "Echoes"), one.setup.build.talents and "talents " .. BN.Talents.Short(
      one.setup.build.talents) or "no talents yet") or one.gear and format("Gear level %d%s, looked at right here.", one.level, one.affixes[1] and ", " .. BN.Plural(#one.affixes, "affix",
        "affixes") or "") or one.near and "Looking at the gear..." or format("Stand next to %s and ask again to see the gear.", one.name))
  local ends, steps = nil, 0

  if one and one.setup then
    ends, steps = BN.Tree.Endless(one.setup.path, 4)
  end

  window.lines[3]:SetText(one and one.setup and (steps > 0 and format("Skill tree: %d steps%s.", steps, ends and ". " .. ends or "") or "") or not one and "" or format("%s%s", Known(one),
    one.class and (one.count > 0 or next(one.casts[1]) or next(one.casts[2])) and format("Seen in fights so far: %s.", BN.Plural(one.count, "Echo", "Echoes")) or
      "While you fight together I note the skills and the Echoes that go off."))
  window.show:Usable(build ~= nil)
end

local function Ask(name)
  local ok, why = Live.Ask(name)

  if not ok then
    BN.Say(why)
  end
end

-- Asks somebody on the character that he plays right now, whatever his talk is called
function BN.LivePerson(name)
  BN.People.Reach(name, function(found) Live.Open(found or name) end)
end

function Live.Open(name)
  UI = BN.UI

  if not window then
    window = UI.Popup("BullNecessitiesLive", 372, 214, 250)

    local body = window.body

    UI.Line(window, "GameFontNormal", 16, -14, 280):SetText("Ask a player")
    window.name = UI.Input(body, 16, -40, 150, 12, "Name", nil, function(text) Ask(text) end)
    UI.Button(body, "Ask", 172, -39, 60, function() Ask(window.name:GetText()) end, "main", 22)
    UI.Button(body, "My target", 238, -39, 118, function()
      window.name:Write("")
      Ask()
    end, "plain", 22)
    window.lines = {}

    for index, y in ipairs({ -74, -116, -146 }) do
      window.lines[index] = UI.Label(body, "GameFontHighlightSmall", 16, y, 340)
    end

    window.lines[2]:SetTextColor(0.98, 0.83, 0.45)
    window.lines[3]:SetTextColor(0.75, 0.7, 0.77)
    UI.Button(body, "Close", 206, -180, 150, function() window:Hide() end, "quiet", 24)
    window.show = UI.Button(body, "Show this build", 16, -180, 182, function()
      local build, real = Live.Build()

      if build then
        window:Hide()
        BN.ShowBuild(build, "live" .. Live.Now().name, real)
      end
    end, "main", 24)
    BN.Every(0.5, Refresh)
  end

  window:Show()
  window:Raise()

  if name and strtrim(name) ~= "" then
    window.name:Write(Clean(name) or "")
    Ask(name)
  elseif UnitExists("target") and UnitIsPlayer("target") and not UnitIsUnit("target", "player") then
    Ask()
  end

  Refresh()
end
