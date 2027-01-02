-- The Echo picker in one small window: whether Echoes are taken for you, only shown, or neither, the cards on the table with what each is worth for your build and why, what's still missing, and a hunt with orbs for what
-- you pick. The cards of Ebonhold's own window get the same words, so nobody has to look at two places. The window is in ViewPicker.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Echoes = BN.Echoes
local format, max, min = string.format, math.max, math.min
local concat = table.concat

local Picker = {}

BN.Picker = Picker

-- "auto": taken for you, "show": you take them yourself and see which one is best, "own": you make your own build, see MyOwn.lua, "off": nothing at all
function Picker.Mode()
  return BN.MyOwn.On() and "own" or BN.opt.echoes and "auto" or BN.opt.picks == "off" and "off" or "show"
end

function Picker.SetMode(mode)
  if mode == "auto" then
    BN.PickAgain()
  end

  if mode == "own" then
    BN.MyOwn.Ask()
    return
  elseif BN.MyOwn.On() then
    BN.MyOwn.Stop(mode == "auto", true)
  end

  BN.opt.echoes, BN.opt.picks = mode == "auto", mode == "off" and "off" or "show"
  BN.Changed()
end

-- What's to be said about a card, in one word and in a few: { word, why, red, green, blue }
function Picker.Words(one)
  if one.word then
    -- while you make your own build it says what there is to know, and not what to do
    return one.word, one.why, one.red, one.green, one.blue
  elseif one.best and one.act == "take" then
    return "Take it", one.why, 1, 0.83, 0.4
  elseif one.best and one.act == "banish" then
    return "Banish it", one.why, 0.98, 0.52, 0.36
  elseif one.best and one.act == "freeze" then
    return "Freeze it", one.why, 0.5, 0.78, 1
  elseif one.never then
    return "Never", one.why, 0.93, 0.4, 0.35
  elseif one.wanted then
    return "Good, too", one.why, 0.56, 0.88, 0.6
  elseif one.full then
    return "Full", one.why, 0.62, 0.6, 0.66
  end

  return "Not needed", one.why, 0.72, 0.69, 0.76
end

-- the choice that's on the table: its cards with their words, and the plan. nil when there's none or no build to go by.
function Picker.Table()
  local cards, build = Echoes.Choice(), BN.Build()

  if cards and build then
    return Echoes.Verdicts(cards, build)
  end
end

-- The words on the cards of Ebonhold's window

local marks = {}

local function Mark(frame)
  local mark = marks[frame]

  if not mark then
    mark = CreateFrame("Frame", nil, frame)
    mark:SetPoint("BOTTOM", frame, "TOP", 0, 4)
    mark:SetWidth(190)
    mark:SetHeight(34)
    mark:SetFrameLevel(frame:GetFrameLevel() + 30)
    BN.UI.Fill(mark, 0.06, 0.045, 0.08, 0.92)
    mark.edge = BN.UI.Edge(mark, 0.9)
    mark.word = BN.UI.Line(mark, "GameFontNormal", 4, -5, 182, "CENTER")
    mark.why = BN.UI.Line(mark, "GameFontHighlightSmall", 4, -20, 182, "CENTER")
    mark:SetScript("OnEnter", function(self) BN.MyOwn.Tip(self, self.one) end)
    mark:SetScript("OnLeave", function() GameTooltip:Hide() end)
    marks[frame] = mark
  end

  return mark
end

-- which card a frame shows: by its name, or else by its place
local function CardOf(frame, list)
  local shown = type(frame.nameText) == "table" and frame.nameText.GetText and frame.nameText:GetText()

  for _, one in ipairs(shown and list or {}) do
    local name = GetSpellInfo(one.card.spellId)

    if name and string.find(shown, name, 1, true) then
      return one
    end
  end

  return list[tonumber(frame.perkIndex) or 0]
end

Picker.CardOf = CardOf

local function DrawMarks()
  local mode = Picker.Mode()
  local list, plan = nil, nil

  if mode == "own" then
    list, plan = BN.MyOwn.Table(), {}
  elseif mode ~= "off" then
    list, plan = Picker.Table()
  end

  for _, mark in pairs(marks) do
    mark:Hide()
  end

  -- without anything to advise it stays quiet
  if not list or plan.act == "ask" and not plan.index then
    return
  end

  for index = 1, 8 do
    local frame = _G["PerkChoice" .. index]
    local one = type(frame) == "table" and frame.IsVisible and frame:IsVisible() and CardOf(frame, list)

    if one then
      local mark = Mark(frame)
      local word, why, r, g, b = Picker.Words(one)

      mark.one = one
      mark.word:SetText(word)
      mark.word:SetTextColor(r, g, b)
      mark.why:SetText(why or "")

      for _, line in ipairs(mark.edge) do
        line:SetTexture(r, g, b, 0.9)
      end

      mark:Show()
    end
  end
end

function Picker.Marks()
  return marks
end

-- The space bar takes the best one, as long as a choice of yours is on the table. Never during a fight: there one jumps with it.

local key, holds = nil, false

local function Space()
  local want = BN.opt.pickspace and not BN.opt.echoes and Picker.Mode() == "show" and Echoes.Choice() and BN.Build() and not UnitAffectingCombat("player") and not InCombatLockdown() and true or false

  if want == holds or InCombatLockdown() then
    return
  elseif not key then
    key = CreateFrame("Button", "BullNecessitiesPickKey", UIParent)
    key:SetScript("OnClick", function() Echoes.DoBest() end)
  end

  holds = want
  ClearOverrideBindings(key)

  if want then
    SetOverrideBindingClick(key, true, "SPACE", "BullNecessitiesPickKey")
  end
end

-- the last moment before a fight in which keys can still be given back
BN.On("PLAYER_REGEN_DISABLED", function()
  if holds then
    holds = false
    ClearOverrideBindings(key)
  end
end)

-- The hunt

local aims = {}                         -- group -> true: only these. Empty: everything that's missing.
local most                              -- orbs at most, nil for as many as may be spent

-- What's still missing of your build, in its order: { { wish, echo, have, asked, can }, ... }. Those that it wants as many of as there are come last, once you have one.
function Picker.Missing(build)
  local mine, list, more, level = Echoes.Mine(), {}, {}, UnitLevel("player")

  for _, wish in ipairs(build and build.echoes or {}) do
    local echo = Echoes.Echo(wish.g, build.class)
    local have, asked = Echoes.Have(mine, wish), Echoes.Asked(wish, build.class)

    if echo and have < asked then
      local which = (wish.n or 0) == 0 and have > 0 and more or list

      which[#which + 1] = { wish = wish, echo = echo, have = have, asked = asked, can = echo.level <= level and Echoes.Unlocked(echo) and true or false }
    end
  end

  for _, one in ipairs(more) do
    list[#list + 1] = one
  end

  return list
end

function Picker.Aims()
  return aims
end

function Picker.Aim(group)
  if group then
    aims[group] = not aims[group] or nil
  else
    aims = {}
  end

  BN.Changed()
end

function Picker.Most(number)
  if number then
    most = max(1, min(999, number))
  end

  return min(most or 20, max(1, BN.Swap.Left()))
end

-- "Everything that's missing", or the names
function Picker.AimWords(build)
  local names = {}

  for _, one in ipairs(Picker.Missing(build)) do
    if aims[one.wish.g] then
      names[#names + 1] = one.echo.name
    end
  end

  return names[2] and BN.Speak("%s and %d more", names[1], #names - 1) or names[1] or "Everything that's missing", names
end

-- asks first, and says what it costs
function Picker.Hunt()
  local build = BN.Build()

  if BN.Swap.On() then
    BN.Swap.Stop()
    return
  elseif not build then
    BN.Say("Follow a build first.")
    return
  end

  local idle = BN.Swap.Idle(build)

  if idle then
    BN.Say(idle)
    return
  end

  local _, names = Picker.AimWords(build)
  local orbs = Picker.Most()
  local wanted = names[1] and {} or nil

  for _, one in ipairs(names[1] and Picker.Missing(build) or {}) do
    if aims[one.wish.g] then
      wanted[one.wish.g] = true
    end
  end

  BN.Guard.Ask({ "hunt", BN.Speak("Spend up to %s?", BN.Tongue(BN.Plural(orbs, "orb"))) }, function() return BN.Speak("I forget what isn't in your build, many at once, and look for %s. Whatever else your build wants is taken, too. Every new choice costs one "
    .. "orb, and what's forgotten is gone for good. It stops as soon as you have it, or with your click.", names[1] and concat(names, ", ", 1, min(4, #names)) or BN.Tongue("everything that's still missing")) .. BN.Swap.OverWords(build) end, function() return BN.Swap.Going(build, orbs) end, "Yes, hunt", function()
    BN.Swap.Start(nil, orbs, wanted)
  end, "Not now", nil, nil, BN.Guard.Endless(orbs), true)
end

-- Moving over from another picker: what it has saved is there while it's switched on. Its lists become a build of yours.

local THEIRS = "EchoPicker"

function Picker.Theirs()
  local saved = _G[THEIRS .. "DB"]
  local lists = type(saved) == "table" and saved.categories

  if type(lists) ~= "table" then
    return nil
  end

  local parts = {}

  for _, name in ipairs({ "pick", "fallback", "avoid", "banish" }) do
    local keys = {}

    for _, one in ipairs(type(lists[name]) == "table" and lists[name] or {}) do
      keys[#keys + 1] = tostring(one)
    end

    parts[#parts + 1] = name .. "=" .. concat(keys, ",")
  end

  local hunt = {}

  for _, one in ipairs(type(saved.hunt) == "table" and saved.hunt or {}) do
    hunt[#hunt + 1] = tostring(one)
  end

  parts[#parts + 1] = "hunt=" .. concat(hunt, ",")

  for name, list in pairs({ targets = saved.huntTargets, desired = saved.desiredCounts }) do
    local keys = {}

    for one, count in pairs(type(list) == "table" and list or {}) do
      keys[#keys + 1] = tostring(one) .. ":" .. tostring(count)
    end

    parts[#parts + 1] = name .. "=" .. concat(keys, ",")
  end

  return BN.ReadBuild("EP2;" .. concat(parts, ";"))
end

function Picker.TakeOver()
  local build = Picker.Theirs()

  if not build then
    BN.Say("There are no lists of another picker here.")
    return
  end

  build.name = BN.Speak("Lists from %s", THEIRS)
  build = BN.AddBuild(build)
  BN.Follow(build)
  BN.Say("Your lists are a build now, and you follow it: %s, %s that you never want.", BN.Plural(#build.echoes, "Echo", "Echoes"), BN.Number(#build.never))
end

BN.Start(function()
  BN.Every(0.25, function()
    DrawMarks()
    Space()
  end)
end)
