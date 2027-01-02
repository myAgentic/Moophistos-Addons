-- Auto target: an attack without a living target takes the nearest enemy first. The game doesn't let an addon choose your target, only a key of yours can do that. So inside a dungeon the keys of your action bars get
-- a click more: "/targetenemy [noexists][dead]", and right behind it the same button as always. Only keys with an attack on them, never one that also heals or helps on another page of the bar, and as soon as you
-- have a living target nothing is different at all.
--
-- Or with every attack, that's Moophisto's own wish: the nearest one in front of you, whoever your target was. Then the key gives the target up first and takes the nearest one, and when there's none in front of you
-- the old one comes back. With Alt held, or with a living enemy as your focus, your target stays. So it does for what one wants to use on somebody chosen: interrupts, taunts, charges, dispels and crowd control. And
-- for combo points, because those are gone with the target: rogues, and druids as a cat.
--
-- It's there for leveling, so it's on in dungeons below level 80. The settings have a list with where else it should be: in all dungeons and raids, everywhere, or nowhere.

local _, BN = ...
local CreateFrame = MooSize.Frame

local format, match, tonumber = string.format, string.match, tonumber

local TOP = 80
local FIND = "/targetenemy [noexists][dead][help]"
local NEAR = "/cleartarget [nomod:alt%s,target=focus,noharm][nomod:alt%s,target=focus,dead]\n/targetenemy [noexists][dead][help]\n/targetlasttarget [noexists]\n/cleartarget [dead]"
-- what somebody uses on an enemy that he has chosen: interrupts, crowd control, taunts, charges, dispels, marks, and what goes on by itself
local CHOSEN = { 1766, 6552, 72, 2139, 57994, 47528, 15487, 34490, 47476, 118, 28271, 28272, 61305, 61721, 5782, 51514, 20066, 710, 9484, 605, 339, 2637, 33786, 60192, 19386, 19503, 1513, 10326, 853, 2094, 6770, 1776, 1833,
  408, 5246, 44572, 6789, 5211, 22570, 64044, 1098, 355, 694, 6795, 62124, 56222, 49576, 20736, 100, 20252, 16979, 49376, 36554, 370, 527, 30449, 19801, 1130, 75, 6603, 5019, 2764 }
local AGAIN = 6                         -- seconds until it looks at the keys again in any case
-- the bars of the game: what their keys are called, their buttons, and the first place of each bar. Bar 1 has other pages.
local BARS = { { "ACTIONBUTTON", "ActionButton", 0 }, { "MULTIACTIONBAR1BUTTON", "MultiBarBottomLeftButton", 60 }, { "MULTIACTIONBAR2BUTTON", "MultiBarBottomRightButton", 48 },
  { "MULTIACTIONBAR3BUTTON", "MultiBarRightButton", 24 }, { "MULTIACTIONBAR4BUTTON", "MultiBarLeftButton", 36 } }
local PAGES = { 0, 72, 84, 96, 108 }    -- the first one, and those of the stances and forms

local Aim = {}

BN.Aim = Aim

local owner = CreateFrame("Frame")
local buttons = {}
local before = {}                       -- key -> what it did before this addon had it
local given, dirty, lookedAt = "", true, 0

Aim.WHERE = { { "off", "Nowhere" }, { "level", "Dungeons below level 80" }, { "dungeons", "All dungeons and raids" }, { "all", "Everywhere" } }
Aim.HOW = { { "near", "With every attack", "The nearest one in front of you, whoever your target was. Hold Alt, or have a living enemy as your focus, and your target stays. Interrupts, taunts, charges, dispels and crowd control never change it, "
  .. "and neither do rogues and cats, because of their combo points." }, { "none", "Only without a living target" } }
Aim.SCAN = { { "off", "Nowhere" }, { "level", "Dungeons below level 80" }, { "dungeons", "All dungeons and raids" } }

-- Does it count where you are? which: "aimwhere", or "scanwhere" for the scan for bosses, which has a list of its own
function Aim.Here(which)
  local where, inside, kind = BN.opt[which or "aimwhere"], IsInInstance()

  inside = inside and (kind == "party" or kind == "raid")

  if where == "level" then
    return inside and kind == "party" and UnitLevel("player") < TOP and BN.Switch.May("level") and true or false
  end

  return where == "all" or where == "dungeons" and inside or false
end

function Aim.Where()
  return BN.opt.aimwhere
end

function Aim.SetWhere(where)
  BN.opt.aimwhere = where
  Aim.Look()
  BN.Changed()
end

function Aim.SetHow(how)
  BN.opt.aimhow = how
  Aim.Look()
  BN.Changed()
end

local chosen                            -- the names of those

local function IsChosen(name)
  if not chosen then
    chosen = {}

    for _, id in ipairs(CHOSEN) do
      chosen[GetSpellInfo(id) or id] = true
    end
  end

  return chosen[name] or false
end

-- Where most of your talent points are: 1, 2 or 3
local function Tree()
  local best, most = 1, -1

  for index = 1, GetNumTalentTabs and GetNumTalentTabs() or 0 do
    local points = select(3, GetTalentTabInfo(index)) or 0

    if points > most then
      best, most = index, points
    end
  end

  return best
end

-- The lines in front of an attack that takes the nearest one each time. A new target stops your swing or your shots, so they begin again with it.
local function Near()
  local class, cat, start = BN.class, "", ""

  if class == "DRUID" then
    cat, start = ",nobonusbar:1", "\n/startattack [harm,nodead,bonusbar:1/3]"
  elseif class == "HUNTER" and GetSpellInfo(75) then
    start = "\n/cast [harm,nodead] !" .. GetSpellInfo(75)
  elseif class == "WARRIOR" or class == "DEATHKNIGHT" or class == "PALADIN" and Tree() ~= 1 or class == "SHAMAN" and Tree() == 2 then
    start = "\n/startattack [harm,nodead]"
  end

  return format(NEAR, cat, cat) .. start
end

-- "harm" for an attack, "help" for a heal or a buff, nil for anything else. What's good for both, like a priest's Penance, counts as help. And whether your target has to stay for it: for something that one uses on
-- somebody chosen, and for a macro of yours, which has its own idea of that.
local function Kind(place)
  local kind, id, _, spell = GetActionInfo(place)
  local name

  if kind == "spell" then
    name = GetSpellInfo(spell or 0)
  elseif kind == "macro" then
    name = GetMacroSpell(id)
  end

  if name and IsHarmfulSpell and IsHarmfulSpell(name) and not (IsHelpfulSpell and IsHelpfulSpell(name)) then
    return "harm", kind == "macro" or IsChosen(name)
  elseif name and (not IsHelpfulSpell or IsHelpfulSpell(name)) then
    return "help"
  end
end

-- An attack on at least one of its pages, and nothing that helps somebody on any of them. And whether your target has to stay for one of them.
local function Attacks(first, index)
  local harm, stays = false, false

  for _, page in ipairs(first == 0 and PAGES or { first }) do
    local kind, stay = Kind(page + index)

    if kind == "help" then
      return false
    end

    harm, stays = harm or kind == "harm", stays or stay or false
  end

  return harm, stays
end

-- the button of the game that a key belongs to: in a vehicle and in a stance bar 1 is another one
local function Click(bar, index)
  if bar[3] == 0 then
    return format("/click [vehicleui] VehicleMenuBarActionButton%d; [bar:1,bonusbar:1/2/3/4/5] BonusActionButton%d; ActionButton%d", index, index, index)
  end

  return format("/click %s%d", bar[2], index)
end

-- A key that clicks on a button of another addon for action bars. Those know the place, too.
local function Theirs(action)
  local name, which = match(action, "^CLICK ([^:]+):?(.*)$")
  local button = name and not match(name, "^BullNecessities") and _G[name]

  if type(button) ~= "table" or not button.GetAttribute then
    return nil
  end

  local ok, place = pcall(button.GetAttribute, button, "action")

  place = tonumber(ok and place) or tonumber(button.action)

  -- those of ElvUI and Bartender also know what lies there in every other stance. With a heal in one of them the key stays as it is.
  for state, other in pairs(type(button.state_actions) == "table" and button.state_actions or {}) do
    if type(button.state_types) == "table" and button.state_types[state] == "action" and tonumber(other) and Kind(tonumber(other)) == "help" then
      return nil
    end
  end

  local kind, stay

  if place and place >= 1 and place <= 120 then
    kind, stay = Kind(place)
  end

  if kind == "harm" then
    return format("/click %s %s", name, which ~= "" and which or "LeftButton"), stay
  end
end

local function Keys()
  local list, seen = {}, {}
  -- a rogue's combo points stay with his target
  local near = BN.opt.aimhow ~= "none" and BN.class ~= "ROGUE" and Near() or nil

  local function Add(key, command, bar, index)
    local action = key and not seen[key] and GetBindingAction(key, true)

    if not action then
      return
    elseif match(action, "^CLICK BullNecessitiesAim") then
      action = before[key] or command
    end

    seen[key] = true

    local harm, line, stay

    if action == command and bar then
      harm, stay = Attacks(bar[3], index)
      line = harm and Click(bar, index) or nil
    elseif action ~= command or not bar then
      line, stay = Theirs(action ~= command and action or command)
    end

    if line then
      list[#list + 1] = { key, (near and not stay and near or FIND) .. "\n" .. line, action }
    end
  end

  for _, bar in ipairs(BARS) do
    for index = 1, 12 do
      local command = bar[1] .. index

      for _, key in ipairs({ GetBindingKey(command) }) do
        Add(key, command, bar, index)
      end
    end
  end

  -- the bars of other addons have keys of their own
  for index = 1, GetNumBindings and GetNumBindings() or 0 do
    local command, one, two = GetBinding(index)

    if command and match(command, "^CLICK ") then
      Add(one, command)
      Add(two, command)
    end
  end

  return list
end

local function Apply()
  if InCombatLockdown() then
    return
  end

  dirty, lookedAt = false, GetTime()

  local list, sign = Aim.Here() and Keys() or {}, ""

  for _, one in ipairs(list) do
    sign = sign .. one[1] .. "=" .. one[2] .. "\n"
  end

  if sign == given then
    return
  end

  given, before = sign, {}
  ClearOverrideBindings(owner)

  for index, one in ipairs(list) do
    local button = buttons[index]

    if not button then
      button = CreateFrame("Button", "BullNecessitiesAim" .. index, UIParent, "SecureActionButtonTemplate")
      button:SetAttribute("type", "macro")
      button:RegisterForClicks("AnyUp")
      buttons[index] = button
    end

    before[one[1]] = one[3]
    button:SetAttribute("macrotext", one[2])
    SetOverrideBindingClick(owner, true, one[1], button:GetName())
  end

  if list[1] and not BN.db.toldAim then
    BN.db.toldAim = true
    BN.Say(BN.opt.aimhow ~= "none" and "Auto target is on: every attack takes the nearest enemy in front of you. Hold Alt to keep the target that you have. The settings say where it does that, and whether it's only for when you have no target." or
      "Auto target is on: an attack without a target takes the nearest enemy in front of you. The settings have a list for where it should do that, or /bull target.")
  end
end

-- so many keys have it right now
function Aim.Count()
  local count = 0

  for _ in pairs(before) do
    count = count + 1
  end

  return count
end

function Aim.Look()
  dirty = true
end

for _, event in ipairs({ "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "SPELLS_CHANGED",
  "UPDATE_MACROS", "PLAYER_TALENT_UPDATE" }) do
  BN.On(event, Aim.Look)
end

BN.Start(function()
  BN.Every(0.5, function()
    if dirty or GetTime() - lookedAt > AGAIN then
      Apply()
    end
  end)
end)
