-- The unit scan: it looks out for the bosses of the dungeon that you're in, and for everybody whose name you've given it with /bull scan. When one of them is close there's a sound and a small window, and a click on
-- that targets him.
--
-- An addon can't ask the game who's around, and it may not target anybody either. But the game only objects to that when somebody with that name is close enough, so an objection means that he's here. That's how
-- unitscan finds rare creatures, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local abs, max, min, sin, pi = math.abs, math.max, math.min, math.sin, math.pi
local format, lower, match = string.format, string.lower, string.match

local EVENT = "ADDON_ACTION_FORBIDDEN"
local EVERY = 0.25                      -- seconds between two names
local OWN = 120                         -- seconds until somebody of your own list is worth a second note
local WIDE, HIGH, PIC = 270, 50, 32
local STAY, GOES = 9, 0.8               -- seconds that the note stays, and that it takes to go
local MOST = 12                         -- so many names one can have on the list

local Spotter = {}

BN.Spotter = Spotter

local listener = CreateFrame("Frame")
local objected = false
local seen = {}                         -- small name -> when: those that are close already
local turn, round = 0, 0
local note, now
local key                               -- the button for the key that targets the boss

listener:SetScript("OnEvent", function() objected = true end)

local function IsClose(name)
  local asked = UIParent:IsEventRegistered(EVENT)

  objected = false
  listener:RegisterEvent(EVENT)

  -- the game would answer with a window that offers to turn this addon off
  if asked then
    UIParent:UnregisterEvent(EVENT)
  end

  local ok = pcall(TargetUnit, name, true)

  if asked then
    UIParent:RegisterEvent(EVENT)
  end

  listener:UnregisterEvent(EVENT)

  return ok and (objected or lower(UnitName("target") or "") == lower(name))
end

-- your own names: { "Hogger", ... }
function Spotter.Names()
  return BN.Under(BN.db, "scan")
end

-- the bosses in here that are alive
local function Bosses()
  local _, list = BN.BossList()
  local names = {}

  for _, boss in ipairs(BN.Aim.Here() and list or {}) do
    if not boss.dead and boss.name and boss.name ~= "" then
      names[#names + 1] = strtrim(boss.name)
    end
  end

  return names
end

local function Macro(name)
  return "/cleartarget\n/targetexact " .. name
end

local function Live(self, elapsed)
  if MouseIsOver(self) then
    now.left = max(now.left, 2)
  else
    now.left = now.left - elapsed
  end

  if now.left <= 0 or now.gone then
    self:Hide()
  else
    self:SetAlpha(min(1, now.left / GOES))
    self.sign:SetAlpha(0.65 + 0.35 * abs(sin(GetTime() * pi)))
  end
end

local function Build()
  note = CreateFrame("Button", "BullNecessitiesSpotter", UIParent)
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  note:SetFrameStrata("HIGH")
  UI.Sizable(note, "spotter", false)
  UI.Place(note, "spotter", 0, 210)
  UI.Drag(note, "spotter")
  UI.Fill(note, 0.12, 0.045, 0.05, 0.95)
  UI.Edge(note, 0.95)
  note.sign = UI.Art(note, "Ratings", 10, -9, PIC, PIC)
  note.sign:SetTexCoord(0, 0.25, 0, 1)
  note.name = UI.Line(note, "GameFontNormal", PIC + 20, -10, WIDE - PIC - 30)
  note.line = UI.Line(note, "GameFontHighlightSmall", PIC + 20, -28, WIDE - PIC - 30)
  note:SetScript("OnUpdate", Live)
  note:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  note:SetScript("OnClick", function(_, which)
    -- the click that targets lies on top of it. This one only comes through during a fight, or with the right button.
    if which == "RightButton" then
      now.gone = true
    end
  end)
  UI.Cover(note, function() return now and not now.gone and Macro(now.name) or nil end, function(which)
    if which ~= "RightButton" then
      now.gone = true
    end
  end)
end

local function Key()
  local bound = GetBindingKey("CLICK BullNecessitiesTarget:LeftButton")

  return bound and (GetBindingText and GetBindingText(bound, "KEY_") or bound) or nil
end

local function Show(name, boss)
  if not note then
    Build()
  end

  now = { name = name, left = STAY }
  BN.Verbatim(note.name, name)
  note.line:SetText(InCombatLockdown() and (Key() and BN.Speak("Close to you. Your key for it: %s", Key()) or "Close to you. After the fight a click here targets him.") or "Close to you. A click here targets him.")
  note:SetAlpha(1)
  note:Show()
  PlaySound(boss and "MapPing" or "RaidWarning")
end

function Spotter.Note()
  return note
end

-- What the key does: the boss that's near first, and otherwise the nearest enemy. It can only be changed outside of a fight, so all of them are in there from the beginning.
local function Prepare(names)
  if InCombatLockdown() then
    return
  end

  local text = "/cleartarget [dead]"

  for index = min(#names, MOST), 1, -1 do
    text = text .. "\n/targetexact " .. names[index]
  end

  text = text .. "\n/targetenemy [noexists]"

  if not key then
    key = CreateFrame("Button", "BullNecessitiesTarget", UIParent, "SecureActionButtonTemplate")
    key:SetAttribute("type", "macro")
    key:RegisterForClicks("AnyUp")
  end

  if key.text ~= text then
    key.text = text
    key:SetAttribute("macrotext", text)
  end
end

-- /bull scan Hogger: on the list, or off it again. Without a name it says who's on it.
function Spotter.Command(name)
  local names = Spotter.Names()

  name = strtrim(name or "")

  if name == "" then
    BN.Say(names[1] and "Looking out for %s. /bull scan with a name takes that one off again." or "/bull scan and a name, like /bull scan Hogger: a note comes up as soon as somebody with that name is close.",
      table.concat(names, ", "))
    return
  end

  for index, one in ipairs(names) do
    if lower(one) == lower(name) then
      table.remove(names, index)
      BN.Say("No longer looking out for %s.", one)
      return
    end
  end

  if #names >= MOST then
    BN.Say("That's %d names already, and more would take too long. /bull scan with one of them takes it off.", MOST)
    return
  end

  names[#names + 1], seen[lower(name)] = name, nil
  BN.Say("Looking out for %s. A note comes up as soon as somebody with that name is close.", name)
end

local function Look()
  if UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
    return
  end

  local bosses, own = Bosses(), Spotter.Names()
  local count = #bosses + #own

  round = round + 1

  if round % 8 == 1 then
    Prepare(bosses)
  end

  if count == 0 then
    return
  end

  -- one after the other, those that aren't close yet
  for _ = 1, count do
    turn = turn % count + 1

    local boss = turn <= #bosses
    local name = boss and bosses[turn] or own[turn - #bosses]
    local at = seen[lower(name)]

    if not at or not boss and GetTime() - at > OWN then
      if lower(UnitName("target") or "") == lower(name) then
        -- you've found him yourself
        seen[lower(name)] = GetTime()
      elseif IsClose(name) then
        seen[lower(name)] = GetTime()
        Show(name, boss)
      end

      return
    end
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  local names = {}

  for _, name in ipairs(BN.db and Spotter.Names() or {}) do
    names[lower(name)] = seen[lower(name)]
  end

  seen = names
end)
BN.On("PLAYER_TARGET_CHANGED", function()
  if now and not now.gone and lower(UnitName("target") or "") == lower(now.name) then
    now.gone = true
  end
end)

BN.Start(function()
  BN.Every(EVERY, Look)
end)
