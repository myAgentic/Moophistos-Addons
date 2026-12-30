-- Auto target: an attack without a living target takes the nearest enemy first. The game doesn't let an addon choose your target, only a key of yours can do that. So inside a dungeon the keys of your action bars get
-- a click more: "/targetenemy [noexists][dead]", and right behind it the same button as always. Only keys with an attack on them, never one that also heals or helps on another page of the bar, and as soon as you
-- have a living target nothing is different at all.
--
-- It's there for leveling, so it's on in dungeons below level 80. The settings have a list with where else it should be: in all dungeons and raids, everywhere, or nowhere.

local _, BN = ...
local CreateFrame = MooSize.Frame

local format, match, tonumber = string.format, string.match, tonumber

local TOP = 80
local FIND = "/targetenemy [noexists][dead][help]"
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
Aim.SCAN = { { "off", "Nowhere" }, { "level", "Dungeons below level 80" }, { "dungeons", "All dungeons and raids" } }

-- Does it count where you are? which: "aimwhere", or "scanwhere" for the scan for bosses, which has a list of its own
function Aim.Here(which)
  local where, inside, kind = BN.opt[which or "aimwhere"], IsInInstance()

  inside = inside and (kind == "party" or kind == "raid")

  if where == "level" then
    return inside and kind == "party" and UnitLevel("player") < TOP and BN.Switch.On("level") and true or false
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

-- "harm" for an attack, "help" for a heal or a buff, nil for anything else. What's good for both, like a priest's Penance, counts as help.
local function Kind(place)
  local kind, id, _, spell = GetActionInfo(place)
  local name

  if kind == "spell" then
    name = GetSpellInfo(spell or 0)
  elseif kind == "macro" then
    name = GetMacroSpell(id)
  end

  if name and IsHarmfulSpell and IsHarmfulSpell(name) and not (IsHelpfulSpell and IsHelpfulSpell(name)) then
    return "harm"
  elseif name and (not IsHelpfulSpell or IsHelpfulSpell(name)) then
    return "help"
  end
end

-- an attack on at least one of its pages, and nothing that helps somebody on any of them
local function Attacks(first, index)
  local harm = false

  for _, page in ipairs(first == 0 and PAGES or { first }) do
    local kind = Kind(page + index)

    if kind == "help" then
      return false
    end

    harm = harm or kind == "harm"
  end

  return harm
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

  if place and place >= 1 and place <= 120 and Kind(place) == "harm" then
    return format("/click %s %s", name, which ~= "" and which or "LeftButton")
  end
end

local function Keys()
  local list, seen = {}, {}

  local function Add(key, command, bar, index)
    local action = key and not seen[key] and GetBindingAction(key, true)

    if not action then
      return
    elseif match(action, "^CLICK BullNecessitiesAim") then
      action = before[key] or command
    end

    seen[key] = true

    local line = action == command and bar and Attacks(bar[3], index) and Click(bar, index) or action ~= command and Theirs(action) or not bar and Theirs(command) or nil

    if line then
      list[#list + 1] = { key, line, action }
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
    button:SetAttribute("macrotext", FIND .. "\n" .. one[2])
    SetOverrideBindingClick(owner, true, one[1], button:GetName())
  end

  if list[1] and not BN.db.toldAim then
    BN.db.toldAim = true
    BN.Say("Auto target is on: an attack without a target takes the nearest enemy in front of you. The settings have a list for where it should do that, or /bull target.")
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
  "UPDATE_MACROS" }) do
  BN.On(event, Aim.Look)
end

BN.Start(function()
  BN.Every(0.5, function()
    if dirty or GetTime() - lookedAt > AGAIN then
      Apply()
    end
  end)
end)
