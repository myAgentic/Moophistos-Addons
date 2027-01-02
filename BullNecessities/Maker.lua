-- Macro Maker: puts a macro together out of skills and what stands between them, like an equation. Each skill has a word in front of it that says how it goes with the one before: "and also" (the same press
-- uses both), "otherwise" (only when the one before doesn't fit) or "next press" (they take turns). Behind it stands who it goes to, and an "if" of its own, with "and" and "or" between the conditions. This
-- is the part that knows how macros are written, ViewMaker.lua has the window.

local _, BN = ...

local concat, find, format, gsub, ipairs, lower, match, random, sub = table.concat, string.find, string.format, string.gsub, ipairs, string.lower, string.match, math.random, string.sub

local Maker = {}

BN.Maker = Maker

Maker.LONG, Maker.LETTERS = 255, 16     -- so many letters fit into a macro, and into its name
Maker.MOST = 10                         -- skills in one macro, and conditions for one skill
Maker.IFS = 6
Maker.TIMES = 40                        -- so often in a row can the same skill stand in the turns

local BLANK = "Interface\\Icons\\INV_Misc_QuestionMark"
local KEEPS = 30                        -- so many are kept for later

-- What one can ask in a macro: { key, how it goes on after "if", what the game calls it }. The other thing that many would like to ask, cooldowns, health, buffs, the game lets no macro ask.
local CONDITIONS = {
  { "shift", "Shift is held", "mod:shift" }, { "ctrl", "Ctrl is held", "mod:ctrl" }, { "alt", "Alt is held", "mod:alt" }, { "nokey", "none of these keys is held", "nomod" }, { "anykey", "Shift, Ctrl or Alt is held", "mod" },
  { "right", "you click with the right button", "button:2" }, { "fight", "you're fighting", "combat" }, { "nofight", "you aren't fighting", "nocombat" },
  { "enemy", "it's an enemy", "harm" }, { "friend", "it's a friend", "help" }, { "alive", "it's alive", "nodead" }, { "dead", "it's dead", "dead" }, { "there", "there is one", "exists" },
  { "nobody", "there is none", "noexists" }, { "stealth", "you're stealthed", "stealth" }, { "nostealth", "you aren't stealthed", "nostealth" },
  { "channel", "you're channeling", "channeling" }, { "nochannel", "you aren't channeling", "nochanneling" }, { "mounted", "you're on a mount", "mounted" },
  { "nomount", "you aren't on a mount", "nomounted" }, { "flying", "you're flying", "flying" }, { "flyable", "one can fly here", "flyable" }, { "swimming", "you're swimming", "swimming" },
  { "inside", "you're under a roof", "indoors" }, { "outside", "you're outdoors", "outdoors" }, { "group", "you're in a group", "group" }, { "raid", "you're in a raid", "group:raid" },
  { "alone", "you're alone", "nogroup" }, { "pet", "your pet is there", "pet" }, { "nopet", "you have no pet", "nopet" }, { "shield", "you wear a shield", "equipped:Shields" },
}
-- two that are never true at the same time
local NEVER = { fight = "nofight", enemy = "friend", alive = "dead", there = "nobody", stealth = "nostealth", channel = "nochannel", mounted = "nomount", inside = "outside", pet = "nopet", shift = "nokey", ctrl = "nokey", anykey = "nokey",
  alt = "nokey", raid = "alone", group = "alone" }

-- who a skill goes to: { key, how it goes on after "on", the game's word for him, says = how it stands in its line, orelse = your target when there's nobody, short = the same with less room, ahead = a line
-- above it takes the next enemy in front of you as your target when you have none (a player's wish, January 1, 2027) }
Maker.WHO = {
  { "target", "your target", says = "on your target" }, { "mouse", "whoever your mouse is over", "mouseover", short = "under your mouse", says = "under your mouse" },
  { "mouseelse", "whoever your mouse is over, or else your target", "mouseover", orelse = true, short = "under your mouse, or target",
    says = "under your mouse, or target" }, { "focus", "your focus", "focus", says = "on your focus" },
  { "focuselse", "your focus, or else your target", "focus", orelse = true, short = "your focus, or target", says = "on your focus, or target" },
  { "me", "yourself", "player", says = "on yourself" }, { "theirs", "your target's target", "targettarget", says = "on your target's target" },
  { "pet", "your pet", "pet", says = "on your pet" },
  { "ahead", "the next enemy in front of you, if you have none", ahead = true, short = "next enemy in front of you", says = "next enemy in front of you" },
}

local AHEAD = "/targetenemy [noexists][dead][help]"     -- a dead one and a friend are none

-- what else can stand in a line: { key, what it does, the command, its picture, the conditions that it begins with }
Maker.DEEDS = {
  { "attack", "Start attacking", "/startattack", "Ability_MeleeDamage" }, { "nearest", "Target the nearest enemy", "/targetenemy", "Ability_Hunter_SniperShot", { { "enemy", no = true }, { "dead", "or" } } },
  { "stopcast", "Stop the cast that's running", "/stopcasting", "Spell_Frost_IceShock" }, { "dismount", "Get off the mount", "/dismount", "Ability_Mount_RidingHorse", { { "mounted" } } },
  { "noform", "Leave the form", "/cancelform", "Ability_Druid_CatForm" }, { "petattack", "Send the pet at the target", "/petattack", "Ability_GhoulFrenzy" },
  { "petback", "Call the pet back", "/petfollow", "Ability_Hunter_BeastCall" }, { "focus", "Make it your focus", "/focus", "Ability_Hunter_MasterMarksman" },
  { "last", "Back to the last target", "/targetlasttarget", "Ability_Hunter_Displacement" }, { "stop", "Stop here, without the rest", "/stopmacro", "Spell_ChargeNegative", { { "mounted" } } },
}

local RAISE = { 7328, 2006, 2008, 50769, 20484, 61999 }  -- skills for the dead, all of their ranks have the same name
local FORMS = { WARRIOR = true, DRUID = true, DEATHKNIGHT = true, ROGUE = true, PRIEST = true, WARLOCK = true, SHAMAN = true }  -- for these the game counts what's on the bar for stances

local function Find(list, key)
  for _, one in ipairs(list) do
    if one[1] == key then
      return one
    end
  end
end

-- all conditions that make sense for this class, for a list to pick from
function Maker.Conditions()
  local list = {}

  for _, one in ipairs(CONDITIONS) do
    list[#list + 1] = one
  end

  local _, class = UnitClass("player")

  for form = 1, FORMS[class or ""] and GetNumShapeshiftForms and GetNumShapeshiftForms() or 0 do
    local _, name = GetShapeshiftFormInfo(form)

    if name then
      list[#list + 1] = { "form" .. form, BN.Speak("you're in %s", name), "stance:" .. form, own = true }
    end
  end

  if #list > #CONDITIONS then
    list[#list + 1] = { "noform", "you're in none of these forms", "nostance" }
  end

  return list
end

function Maker.Condition(key)
  return Find(Maker.Conditions(), key) or match(key or "", "^form(%d+)$") and { key, BN.Speak("you're in form %s", match(key, "%d+")), "stance:" .. match(key, "%d+"), own = true } or nil
end

-- The pieces

-- one skill, item or deed for the list. how: "also", "else" or "next", how it goes with the one before
function Maker.Spell(name, icon)
  return { kind = "spell", name = name, icon = icon }
end

function Maker.Item(id, name, icon)
  return { kind = "item", id = id, name = name, icon = icon }
end

function Maker.Deed(key)
  local deed = Find(Maker.DEEDS, key)
  local ifs = {}

  for index, one in ipairs(deed[5] or {}) do
    ifs[index] = { one[1], one[2], no = one.no }
  end

  return { kind = "deed", key = key, ifs = ifs }
end

-- What the lines have no words for stays what it is, a text: { text, name, icon, steps = {} }. Nothing of it gets lost, and it can be changed just the same.
function Maker.Text(body, name, icon)
  return { text = body, name = name, icon = icon, steps = {}, reset = {} }
end

-- is there nothing in it yet?
function Maker.Empty(recipe)
  for _, step in ipairs(recipe.steps) do
    if not Maker.Blank(step) then
      return false
    end
  end

  return strtrim(recipe.text or "") == ""
end

-- what stands in the window for it: its name and its picture
function Maker.Name(step)
  if not step.kind then
    return BN.Tongue(step.hint or "A skill")
  elseif step.kind == "deed" then
    return BN.Tongue(Find(Maker.DEEDS, step.key)[2])
  elseif step.kind == "slot" then
    return BN.Tongue(step.slot == 13 and "Upper trinket" or "Lower trinket")
  end

  return step.name
end

function Maker.Icon(step)
  if step.kind == "deed" then
    return "Interface\\Icons\\" .. Find(Maker.DEEDS, step.key)[4]
  elseif step.kind == "slot" then
    return GetInventoryItemTexture("player", step.slot) or "Interface\\Icons\\INV_Misc_Orb_01"
  elseif step.kind == "item" then
    return step.icon or select(10, GetItemInfo(step.id)) or BLANK
  end

  return step.icon or step.name and select(3, GetSpellInfo(step.name)) or BLANK
end

-- a place that waits for a skill, in the examples
function Maker.Blank(step)
  return step.kind == nil
end

-- can you use that right now? A skill that you don't know, or a thing that isn't there, does nothing.
function Maker.Known(step)
  if step.kind == "spell" then
    return step.name ~= nil and GetSpellInfo(step.name) ~= nil
  elseif step.kind == "item" then
    return (GetItemCount(step.id) or 0) > 0 or IsEquippedItem(step.id) and true or false
  elseif step.kind == "slot" then
    return GetInventoryItemLink("player", step.slot) ~= nil
  end

  return step.kind == "deed"
end

-- what the game calls it
local function Word(step)
  if step.kind == "slot" then
    return tostring(step.slot)
  end

  local stays = step.stays and "!" or ""

  if step.kind == "spell" and step.rank then
    return stays .. step.name .. "(" .. step.rank .. ")"
  elseif step.kind == "spell" and find(step.name, "%)$") then
    return stays .. step.name .. "()"   -- or the game takes the words in brackets for the rank
  end

  return stays .. step.name
end

-- The conditions of one skill, split at "or": { { condition, ... }, ... }
local function Groups(step)
  local groups = { {} }

  for index, one in ipairs(step.ifs or {}) do
    if index > 1 and one[2] == "or" then
      groups[#groups + 1] = {}
    end

    local group = groups[#groups]

    group[#group + 1] = one
  end

  return groups
end

local function Raises(step)
  for _, id in ipairs(RAISE) do
    if step.kind == "spell" and step.name == GetSpellInfo(id) then
      return true
    end
  end

  return false
end

-- can these two never be true at the same time?
function Maker.Against(one, other)
  return NEVER[one] == other or NEVER[other] == one
end

-- is he somebody to help or to hurt? What the skill is made for says it.
local function Kind(step)
  if step.kind ~= "spell" then
    return "exists"
  end

  local harm, help = IsHarmfulSpell(step.name), IsHelpfulSpell(step.name)

  return harm and not help and "harm" or help and not harm and "help" or "exists"
end

local function Code(one)
  local condition = Maker.Condition(one[1])
  local code = condition and condition[3] or nil

  -- turned around: "combat" is "nocombat", and "nocombat" is "combat"
  return code and one.no and (match(code, "^no(.+)$") or "no" .. code) or code
end

-- turned around it's the other one
local OTHER = { nobody = "there", there = "nobody", dead = "alive", alive = "dead" }

-- the brackets of one skill, "" when it's always used
local function Brackets(step)
  local who = Find(Maker.WHO, step.on or "target") or Maker.WHO[1]
  local sets, whole = {}, false

  local function Add(unit)
    for _, group in ipairs(Groups(step)) do
      local words, about = {}, {}

      for _, one in ipairs(group) do
        words[#words + 1] = Code(one)
        about[one.no and OTHER[one[1]] or one[1]] = true
      end

      if unit then
        -- somebody who doesn't fit isn't meant: a dead one, or an enemy for a heal
        if not (about.dead or about.alive or about.nobody) and unit ~= "player" then
          table.insert(words, 1, Raises(step) and "dead" or "nodead")
        end

        if not (about.enemy or about.friend or about.there or about.nobody) and unit ~= "player" then
          table.insert(words, 1, Kind(step))
        end

        table.insert(words, 1, "@" .. unit)
      end

      whole = whole or #words == 0
      sets[#sets + 1] = "[" .. concat(words, ",") .. "]"
    end
  end

  if who[3] then
    Add(who[3])
  end

  if not who[3] or who.orelse then
    Add(nil)
  end

  -- always, without a word about whom
  if #sets == 1 and sets[1] == "[]" then
    return "", true
  end

  return concat(sets) .. " ", whole
end

-- The lines

-- The skills the way they belong together: { line = { clause = { step, ... }, ... }, ... }. "and also" begins a line, "otherwise" a clause. Places that are still empty are left out.
function Maker.Lines(recipe)
  local lines, before = {}, nil

  for _, step in ipairs(recipe.steps) do
    -- a deed is a command of its own, nothing can be hung onto it
    local how = (not before or step.kind == "deed" or before.kind == "deed") and "also" or step.how or "also"

    if Maker.Blank(step) then
      how = nil
    else
      before = step
    end

    if not how then
      -- nothing to do yet
    elseif how == "also" then
      lines[#lines + 1] = { { step } }
    elseif how == "else" then
      local line = lines[#lines]

      line[#line + 1] = { step }
    else
      local line = lines[#lines]
      local clause = line[#line]

      clause[#clause + 1] = step
    end
  end

  return lines
end

-- how it really goes with the one before, see above
function Maker.How(recipe, index)
  local step, before = recipe.steps[index], recipe.steps[index - 1]

  return step and (not before and "first" or (step.kind == "deed" or before.kind == "deed") and "also" or step.how or "also") or nil
end

-- the conditions of a turn count for all of its skills, so only the first one has some
function Maker.Leads(recipe, index)
  return Maker.How(recipe, index) ~= "next"
end

-- do some of them take turns?
function Maker.Turns(recipe)
  for index = 2, #recipe.steps do
    if Maker.How(recipe, index) == "next" then
      return true
    end
  end

  return false
end

-- How often in a row it has its turn. Ten traps one after the other are one line with a number, not ten lines.
function Maker.Times(recipe, index)
  local step = recipe.steps[index]

  return step and (Maker.How(recipe, index) == "next" or Maker.How(recipe, index + 1) == "next") and step.times or 1
end

local function Reset(recipe)
  local reset, list = recipe.reset or {}, {}

  list[#list + 1] = (reset.after or 0) > 0 and tostring(reset.after) or nil
  list[#list + 1] = reset.fight and "combat" or nil
  list[#list + 1] = reset.target and "target" or nil

  return list[1] and "reset=" .. concat(list, "/") .. " " or ""
end

local function Line(recipe, line)
  local first = line[1][1]

  if first.kind == "deed" then
    return strtrim(Find(Maker.DEEDS, first.key)[3] .. " " .. Brackets(first))
  end

  local turns, parts = false, {}

  for _, clause in ipairs(line) do
    turns = turns or #clause > 1
  end

  for index, clause in ipairs(line) do
    local words = {}

    for _, step in ipairs(clause) do
      for _ = 1, #clause > 1 and step.times or 1 do
        words[#words + 1] = Word(step)
      end
    end

    parts[index] = Brackets(clause[1]) .. (#clause > 1 and Reset(recipe) or "") .. concat(words, ", ")
  end

  return (turns and "/castsequence " or first.kind == "spell" and "/cast " or "/use ") .. concat(parts, "; ")
end

-- The line for its picture. One that somebody has written by hand stays, unless the skill that it names is gone.
local function Shown(recipe)
  for _, step in ipairs(recipe.showfor and recipe.steps or {}) do
    if lower(step.name or "") == recipe.showfor then
      return recipe.show
    end
  end

  return not recipe.showfor and recipe.show or "#showtooltip"
end

-- the text of the macro. show: the game shows the picture and the tooltip of whatever comes next.
function Maker.Write(recipe)
  if recipe.text then
    return recipe.text
  end

  local lines, shows, ahead = {}, false, false

  for _, line in ipairs(Maker.Lines(recipe)) do
    for _, clause in ipairs(ahead and {} or line) do
      if not ahead and clause[1].kind ~= "deed" and clause[1].on == "ahead" then
        ahead = true
        lines[#lines + 1] = AHEAD
      end
    end

    lines[#lines + 1] = Line(recipe, line)
    shows = shows or line[1][1].kind ~= "deed"
  end

  if shows or recipe.show and lines[1] then
    table.insert(lines, 1, Shown(recipe))
  end

  return concat(lines, "\n")
end

-- How many letters it has without its "if", when every skill in it has the same one. Otherwise nil.
local function Plain(recipe)
  local same, count = nil, 0
  local copy = {}

  for key, value in pairs(recipe) do
    copy[key] = value
  end

  copy.steps = {}

  for index, step in ipairs(recipe.steps) do
    local words, other = {}, {}

    for place, one in ipairs(Maker.Leads(recipe, index) and step.ifs or {}) do
      words[place] = one[1] .. (place > 1 and one[2] or "") .. (one.no and "!" or "")
    end

    if Maker.Leads(recipe, index) then
      words = concat(words, " ")
      count = count + 1

      if words == "" or same and same ~= words then
        return nil
      end

      same = words
    end

    for key, value in pairs(step) do
      other[key] = key ~= "ifs" and value or nil
    end

    copy.steps[index] = other
  end

  return count > 1 and #Maker.Write(copy) or nil
end

-- What's wrong with it, the worst first: { words, hard = it can't be used like that }
function Maker.Flaws(recipe)
  local list, body = {}, Maker.Write(recipe)

  if strtrim(body) == "" then
    return { { BN.Tongue("Put a skill in first."), hard = true, empty = true } }
  end

  if #body > Maker.LONG then
    local plain = Plain(recipe)

    -- the same "if" in each line takes the most room, and nobody sees that by himself
    list[#list + 1] = { BN.Speak("%d letters too many. Take a skill or a condition out.", #body - Maker.LONG) .. (plain and " " .. BN.Speak("All of them have the same if. Without it: %d letters.", plain) or ""), hard = true }
  end

  for _, line in ipairs(Maker.Lines(recipe)) do
    for index, clause in ipairs(line) do
      local _, whole = Brackets(clause[1])

      if whole and line[index + 1] then
        list[#list + 1] = { BN.Speak("%s never gets its turn: %s has no \"if\", so it's always used. Give it one, or put it last.", Maker.Name(line[index + 1][1]), Maker.Name(clause[1])) }
        break
      end
    end
  end

  for index, step in ipairs(recipe.steps) do
    for _, group in ipairs(Maker.Leads(recipe, index) and Groups(step) or {}) do
      local has = {}

      for _, one in ipairs(group) do
        has[one[1]] = not one.no and one or nil
      end

      for one, other in pairs(NEVER) do
        if has[one] and has[other] then
          list[#list + 1] = { BN.Speak("%s: \"%s\" and \"%s\" are never true at the same time. Did you mean \"or\"?", Maker.Name(step), BN.Tongue(Find(CONDITIONS, one)[2]), BN.Tongue(Find(CONDITIONS, other)[2])) }
          break
        end
      end
    end
  end

  for _, step in ipairs(recipe.steps) do
    if Maker.Blank(step) then
      list[#list + 1] = { BN.Tongue("There's an empty place. Put a skill into it, or take it out.") }
      break
    end
  end

  for _, step in ipairs(recipe.steps) do
    if not Maker.Blank(step) and not Maker.Known(step) then
      list[#list + 1] = { BN.Speak(step.kind == "spell" and "You don't know %s right now." or step.kind == "slot" and "You have no trinket there: %s." or "You don't have %s right now.", Maker.Name(step)) }
      break
    end
  end

  return list
end

-- In words

local function Several(names)
  if #names < 2 then
    return names[1] or ""
  end

  return BN.Speak("%s and %s", concat(names, ", ", 1, #names - 1), names[#names])
end

-- "Shift is held and you're in a fight, or it's dead"
function Maker.When(step)
  local groups = {}

  if not step.ifs or not step.ifs[1] then
    return nil
  end

  for index, group in ipairs(Groups(step)) do
    local words = {}

    for place, one in ipairs(group) do
      local condition = Maker.Condition(one[1])
      local text = condition and (condition.own and condition[2] or BN.Tongue(condition[2])) or "?"

      words[place] = one.no and BN.Speak("not: %s", text) or text
    end

    groups[index] = Several(words)
  end

  local text = groups[1]

  for index = 2, #groups do
    text = BN.Speak("%s, or %s", text, groups[index])
  end

  return text
end

local function Called(step)
  local who = Find(Maker.WHO, step.on or "target")

  return who and (who[3] or who.ahead) and step.kind ~= "deed" and BN.Speak("%s on %s", Maker.Name(step), BN.Tongue(who[2])) or Maker.Name(step)
end

-- when the turns begin anew
local function Anew(recipe)
  local reset, list = recipe.reset or {}, {}

  list[#list + 1] = (reset.after or 0) > 0 and BN.Speak("you haven't pressed it for %d seconds", reset.after) or nil
  list[#list + 1] = reset.fight and BN.Tongue("the fight ends") or nil
  list[#list + 1] = reset.target and BN.Tongue("you change your target") or nil

  local text = list[1]

  for index = 2, #list do
    text = BN.Speak("%s, or %s", text, list[index])
  end

  return text and BN.Speak("It begins with %s again when %s.", "%s", text) or nil
end

-- What it does, in whole sentences
function Maker.Say(recipe)
  if recipe.text then
    return (gsub(recipe.text, "|", "||"))
  end

  local lines, said, index = Maker.Lines(recipe), {}, 1

  while lines[index] do
    local line = lines[index]
    local first = line[1][1]
    local start = #said == 0

    if first.kind == "deed" then
      said[#said + 1] = first.ifs and first.ifs[1] and BN.Speak("%s, if %s.", Maker.Name(first), Maker.When(first)) or Maker.Name(first) .. "."
    elseif #line == 1 and #line[1] == 1 then
      -- skills in a row with the same "if" are one sentence
      local names, brackets = { Called(first) }, Brackets(first)

      while lines[index + 1] and #lines[index + 1] == 1 and #lines[index + 1][1] == 1 and lines[index + 1][1][1].kind ~= "deed" and Brackets(lines[index + 1][1][1]) == brackets do
        index = index + 1
        names[#names + 1] = Called(lines[index][1][1])
      end

      local when, all = first.ifs and first.ifs[1] and Maker.When(first), Several(names)

      if #names > 1 then
        said[#said + 1] = when and BN.Speak(start and "Each press uses all of these that are ready, if %s: %s." or "Also, if %s, all of these that are ready: %s.", when, all) or
          BN.Speak(start and "Each press uses all of these that are ready: %s." or "Also all of these that are ready: %s.", all)
      else
        said[#said + 1] = when and BN.Speak(start and "Uses %s, if %s." or "Also uses %s, if %s.", all, when) or BN.Speak(start and "Uses %s." or "Also uses %s.", all)
      end
    else
      for place, clause in ipairs(line) do
        local lead, names = clause[1], {}
        local when = lead.ifs and lead.ifs[1] and Maker.When(lead)

        for number, step in ipairs(clause) do
          names[number] = number == 1 and Called(step) or Maker.Name(step)

          if #clause > 1 and (step.times or 1) > 1 then
            names[number] = BN.Speak("%s (%d times)", names[number], step.times)
          end
        end

        local all = concat(names, ", ")

        if #clause > 1 then
          said[#said + 1] = when and BN.Speak(place > 1 and "Otherwise, if %s, one with each press, in this order: %s." or "If %s, one with each press, in this order: %s.", when, all) or
            BN.Speak(place > 1 and "Otherwise one with each press, in this order: %s." or "One with each press, in this order: %s.", all)

          local anew = Anew(recipe)

          said[#said + 1] = BN.Tongue("It waits for one that isn't ready yet.")
          said[#said + 1] = anew and format(anew, Maker.Name(lead)) or nil
        else
          said[#said + 1] = when and BN.Speak(place > 1 and "Otherwise, if %s, %s." or "If %s, it uses %s.", when, all) or BN.Speak(place > 1 and "Otherwise %s." or "Uses %s.", all)
        end
      end
    end

    index = index + 1
  end

  return concat(said, " ")
end

-- Reading one: what somebody has written by hand, or got from somebody else. Returns the recipe, or nil and the line that it can't say with its own words.

-- "[mod:shift,combat][harm] Fireball" -> the step's who and if, and the rest of the text
local function Opened(text)
  local groups, unit, orelse = {}, nil, nil
  local rest = strtrim(text)

  while match(rest, "^%[") do
    local inside, after = match(rest, "^%[([^%]]*)%]%s*(.*)$")

    if not inside then
      return nil
    end

    local group, at = {}, nil

    for word in string.gmatch(inside, "[^,]+") do
      word = lower(strtrim(word))

      local who = match(word, "^@(%w+)$") or match(word, "^target=(%w+)$")

      if who then
        at = who
      elseif word ~= "" then
        group[#group + 1] = word
      end
    end

    groups[#groups + 1] = { at = at, words = group }
    rest = after
  end

  return groups, rest
end

local CODES                             -- "mod:shift" -> "shift"
local SAME = { ["modifier"] = "mod", ["form"] = "stance", ["noform"] = "nostance", ["worn"] = "equipped", ["btn"] = "button", ["nomodifier"] = "nomod" }

local function Key(word)
  if not CODES then
    CODES = {}

    for _, one in ipairs(CONDITIONS) do
      CODES[lower(one[3])] = one[1]
    end
  end

  local head, tail = match(word, "^(%a+):?(.*)$")

  if not head then
    return nil
  end

  word = (SAME[head] or head) .. (tail ~= "" and ":" .. tail or "")

  if CODES[word] then
    return CODES[word]
  elseif match(word, "^stance:%d+$") then
    return "form" .. match(word, "%d+")
  elseif word == "nostance" or word == "stance" then
    return "noform", word == "stance" or nil
  elseif sub(word, 1, 2) == "no" and CODES[sub(word, 3)] then
    return CODES[sub(word, 3)], true
  elseif CODES["no" .. word] then
    return CODES["no" .. word], true
  end
end

-- words about what somebody is, and about whether he lives
local ABOUT = { harm = 1, help = 1, exists = 1, noharm = 1, nohelp = 1, noexists = 1, dead = 2, nodead = 2 }

-- what the brackets say, put into the step. false when there's something in them that isn't in the lists.
local function Fill(step, groups)
  local units, plain, named = {}, 0, 0

  for _, group in ipairs(groups) do
    if group.at and group.at ~= "target" then
      units[group.at], named = true, named + 1
      units.last = group.at
    else
      plain = plain + 1
    end
  end

  local who = units.last

  for unit in pairs(units) do
    if unit ~= "last" and unit ~= who then
      return false
    end
  end

  -- "or else your target" is written as the same once more without him
  if who and plain > 0 and plain ~= named then
    return false
  end

  for _, one in ipairs(who and Maker.WHO or {}) do
    if one[3] == who and (one.orelse or false) == (plain > 0) then
      step.on = one[1]
    end
  end

  if who and not step.on then
    return false
  end

  step.ifs = {}

  local from = who and plain > 0 and named + 1 or 1

  for index = from, #groups do
    local words, about, nobody = {}, { 0, 0, 0 }, false

    for _, word in ipairs(groups[index].words) do
      about[ABOUT[word] or 3] = about[ABOUT[word] or 3] + 1
      nobody = nobody or word == "noexists"
    end

    for _, word in ipairs(groups[index].words) do
      local kind = ABOUT[word]
      -- one of each comes by itself with somebody else than the target
      local own = who and plain == 0 and who ~= "player" and kind and about[kind] == 1 and not nobody and word == (kind == 1 and Kind(step) or kind == 2 and (Raises(step) and "dead" or "nodead"))

      if not own then
        words[#words + 1] = word
      end
    end

    -- one of several has to say something, or the others would never count
    for _, word in ipairs(#words == 0 and #groups > from and groups[index].words or {}) do
      words[1] = ABOUT[word] == 1 and word or words[1]
    end

    if #words == 0 and #groups > from then
      return false
    end

    for place, word in ipairs(words) do
      local key, no = Key(word)

      if not key then
        return false
      end

      step.ifs[#step.ifs + 1] = { key, #step.ifs > 0 and (place == 1 and "or" or "and") or nil, no = no }
    end
  end

  return #step.ifs <= Maker.IFS
end

local function Step(word)
  word = gsub(strtrim(word), "%(%)$", "")

  local slot = tonumber(word)

  if slot == 13 or slot == 14 then
    return { kind = "slot", slot = slot }
  elseif slot or word == "" then
    return nil
  end

  local stays = sub(word, 1, 1) == "!" or nil       -- a second press doesn't switch it off again

  word = stays and strtrim(sub(word, 2)) or word

  if word == "" then
    return nil
  end

  -- "Frostbolt(Rank 4)" is a rank, "Mangle (Cat)" is a name. One of somebody else's class has to be told by its number.
  local base, rank = match(word, "^(.-)%s*%(([^%(%)]+)%)$")
  local name, _, icon = GetSpellInfo(word)
  local plain = base and GetSpellInfo(base)

  if base and (name and name == plain or not name and (plain or find(rank, "%d"))) then
    name, icon = plain or base, icon or select(3, GetSpellInfo(base))
  else
    rank = nil
  end

  if name then
    local step = Maker.Spell(name, icon)

    step.stays, step.rank = stays, rank

    return step
  end

  local thing, link = GetItemInfo(word)

  if thing and not stays then
    return Maker.Item(tonumber(match(link or "", "item:(%d+)")), thing, select(10, GetItemInfo(word)))
  end

  -- a skill of somebody else's class
  local step = Maker.Spell(word)

  step.stays = stays

  return step
end

-- once more the same one
local function Same(step, other)
  return step.kind == other.kind and step.name == other.name and step.id == other.id and step.slot == other.slot and step.rank == other.rank and step.stays == other.stays
end

function Maker.Read(body, name)
  local recipe = { name = name, steps = {}, reset = {} }
  local ahead                           -- the line that takes the next enemy, until it's clear whose it is
  local again                           -- when the turns begin anew. There's one answer for the whole macro.

  for line in string.gmatch((body or "") .. "\n", "([^\n]*)\n") do
    line = strtrim(line)

    local command, rest = match(line, "^(/%S+)%s*(.*)$")
    local deed

    command = command and lower(command)

    for _, one in ipairs(Maker.DEEDS) do
      deed = one[3] == command and one or deed
    end

    if line == "" or lower(line) == "#showtooltip" then
      -- its picture, that comes by itself
    elseif match(lower(line), "^#show") then
      if recipe.show then
        return nil, line
      end

      recipe.show = line
    elseif deed then
      local step = { kind = "deed", key = deed[1] }
      local groups, after = Opened(rest)

      if not groups or after ~= "" or not Fill(step, groups) or step.on then
        return nil, line
      end

      recipe.steps[#recipe.steps + 1] = step
      ahead = gsub(lower(line), "%s", "") == gsub(AHEAD, "%s", "") and #recipe.steps or nil
    elseif command == "/cast" or command == "/use" or command == "/castsequence" then
      local turns = false

      for index, clause in ipairs({ strsplit(";", rest) }) do
        local groups, after = Opened(clause)

        if not groups or after == "" then
          return nil, line
        end

        local words = { after }

        if command == "/castsequence" then
          local reset, more = match(after, "^reset=(%S+)%s+(.+)$")

          if reset then
            after = more

            for word in string.gmatch(lower(reset), "[^/]+") do
              if tonumber(word) then
                recipe.reset.after = tonumber(word)
              elseif word == "combat" then
                recipe.reset.fight = true
              elseif word == "target" then
                recipe.reset.target = true
              else
                return nil, line
              end
            end
          end

          words = { strsplit(",", after) }
          reset = lower(reset or "")

          -- two different ones, or one for a skill that stands alone: the lines can't say that
          if #words > 1 and again and again ~= reset or #words == 1 and reset ~= "" then
            return nil, line
          end

          again, turns = #words > 1 and reset or again, turns or #words > 1
        end

        local last                      -- the one before in these turns. The first one has the "if", so it stays by itself.

        for place, word in ipairs(words) do
          local step = Step(word)

          if not step or place == 1 and not Fill(step, groups) then
            return nil, line
          end

          -- right behind that line it's one piece with it
          if ahead and not step.on and index == 1 and place == 1 then
            table.remove(recipe.steps, ahead)
            step.on = "ahead"
          end

          ahead = nil

          if last and Same(last, step) and (last.times or 1) < Maker.TIMES then
            last.times = (last.times or 1) + 1
          else
            step.how = place > 1 and "next" or index > 1 and "else" or #recipe.steps > 0 and "also" or nil
            recipe.steps[#recipe.steps + 1] = step
            last = place > 1 and step or nil
          end
        end
      end

      if command == "/castsequence" and not turns then
        return nil, line
      end
    else
      return nil, line
    end
  end

  if #recipe.steps == 0 or #recipe.steps > Maker.MOST then
    return nil
  end

  local shown = recipe.show and match(lower(recipe.show), "^#%a+%s+(.+)$")

  for _, step in ipairs(recipe.steps) do
    recipe.showfor = shown and lower(step.name or "") == shown and shown or recipe.showfor
  end

  return recipe
end

-- Keeping them, and into the game

local function All()
  return BN.Under(BN.db, "makes")
end

local function Class()
  return select(2, UnitClass("player")) or ""
end

-- an empty one
function Maker.New(recipe)
  recipe = recipe or { steps = {} }
  recipe.reset = recipe.reset or { after = 10, fight = true }
  recipe.id = format("%d.%d", time(), random(999999))

  return recipe
end

-- those of this class, the newest first
function Maker.List()
  local list = {}

  for _, recipe in ipairs(All()) do
    if recipe.class == Class() then
      list[#list + 1] = recipe
    end
  end

  table.sort(list, function(a, b) return (a.at or 0) > (b.at or 0) end)

  return list
end

-- its name in the game: the one that you've given it, or the one of its first skill
function Maker.Title(recipe)
  local name = strtrim(recipe.name or "")

  for _, step in ipairs(recipe.steps) do
    name = name == "" and step.kind and step.kind ~= "deed" and Maker.Name(step) or name
  end

  name = name == "" and "Moo" or gsub(name, "[|\"\n]", "")

  -- not in the middle of a letter that has several bytes
  if #name > Maker.LETTERS then
    name = strtrim((gsub(sub(name, 1, Maker.LETTERS), "[\192-\255][\128-\191]*$", "")))
  end

  return name
end

function Maker.Keep(recipe)
  local all, there = All(), false

  recipe.at, recipe.class = time(), Class()

  -- after a new login the one in the window and the one that's kept are two things
  for index, one in ipairs(all) do
    if one == recipe or one.id and one.id == recipe.id then
      all[index], there = recipe, true
    end
  end

  if there then
    return
  end

  all[#all + 1] = recipe

  while #all > KEEPS do
    local oldest = 1

    for index, one in ipairs(all) do
      oldest = (one.at or 0) < (all[oldest].at or 0) and index or oldest
    end

    table.remove(all, oldest)
  end
end

function Maker.Forget(recipe)
  for index, one in ipairs(All()) do
    if one == recipe or one.id and one.id == recipe.id then
      table.remove(All(), index)
      return
    end
  end
end

-- is it on one of the bars?
local function OnBars(index)
  for slot = 1, 120 do
    local kind, id = GetActionInfo(slot)

    if kind == "macro" and id == index then
      return true
    end
  end

  return false
end

-- Puts it into the game and onto the mouse. One that has been put there before is changed, so that what's on your bars does the new thing right away. own: only for this character. Returns false and why not.
function Maker.Put(recipe, own)
  local flaw = Maker.Flaws(recipe)[1]

  if UnitAffectingCombat("player") then
    return false, "Not in a fight. The game doesn't allow it."
  elseif flaw and flaw.hard then
    return false, flaw[1]
  end

  local name, body, made = Maker.Title(recipe), Maker.Write(recipe), recipe.made

  Maker.Keep(recipe)

  for _, have in ipairs(made and BN.Macros.List() or {}) do
    if have.name == made.name and strtrim(have.body) == strtrim(made.body) then
      -- another one could have the new name already
      name = (name == have.name or GetMacroIndexByName(name) == 0) and name or have.name
      -- a text keeps the picture that its macro has
      EditMacro(have.index, name, not recipe.text and 1 or nil, body)
      recipe.made = { name = name, body = body }

      local index = GetMacroIndexByName(name)

      if index == 0 or OnBars(index) then
        return true, BN.Speak("Changed: %s. What's on your bar does the new thing now.", name)
      end

      PickupMacro(index)

      return true, BN.Speak("Changed: %s. It hangs on your mouse now, drop it on an action bar.", name)
    end
  end

  local ok, words = BN.Macros.Add({ name = name, icon = recipe.text and recipe.icon or BLANK, body = body }, own)

  for _, have in ipairs(ok and BN.Macros.List() or {}) do
    if have.body == body then
      recipe.made = { name = have.name, body = body }
    end
  end

  return ok, words
end

-- Examples: { name, what it's good for, the recipe, short = the same in a few words }. The empty places say what belongs there.
Maker.EXAMPLES = {
  { "Everything at once", "For your big moments: each press uses all of them that are ready.", short = "Big skills and both trinkets with one press", function() return { steps = { { hint = "A big skill" }, { hint = "Another one", how = "also" }, { kind = "slot", slot = 13,
    how = "also" }, { kind = "slot", slot = 14, how = "also" } } } end },
  { "One key, two skills", "The first one while Shift is held, otherwise the second one.", short = "Hold Shift for the first, let go for the second", function() return { steps = { { hint = "The one with Shift", ifs = { { "shift" } } }, { hint = "The one without",
    how = "else" } } } end },
  { "Skills in turns", "Each press uses the next one, and after the fight it begins with the first one again.", short = "Each press uses the next one", function() return { steps = { { hint = "The first one" }, { hint = "Then this one", how = "next" },
    { hint = "And then this one", how = "next" } }, reset = { fight = true, after = 10 } } end },
  { "Heal whoever my mouse is over", "On somebody's frame or in the world, without taking them as your target first. When there's nobody, it goes to your target.", short = "Without changing your target", function() return { steps = { { hint =
    "Your heal", on = "mouseelse" } } } end },
  { "Interrupt my focus", "Your focus is who you've set with /focus. The interrupt goes there, and your target stays. Without a focus it goes to your target.", short = "Your target stays the same", function() return { steps = { { hint =
    "Your interrupt", on = "focuselse" } } } end },
  { "On myself with Alt", "With Alt held it goes to you, otherwise to your target.", short = "Hold Alt for you, otherwise your target", function() return { steps = { { hint = "A heal or a shield", on = "me", ifs = { { "alt" } } }, { hint = "The same one again",
    how = "else" } } } end },
  { "In a fight, and in between", "One button, two jobs: a skill for the fight, and something else outside of it, like food or a mount.", short = "One button, two jobs", function() return { steps = { { hint = "The one for fights", ifs = {
    { "fight" } } }, { hint = "The one for in between", how = "else" } } } end },
  { "Always with a target", "Takes the nearest enemy when you have none, starts attacking, and then uses the skill.", short = "Takes the nearest enemy when you have none", function() return { steps = { Maker.Deed("nearest"), Maker.Deed("attack"), { hint = "Your attack",
    how = "also" } } } end },
}
