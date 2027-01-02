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
local RANGE, TALL = 30, 25              -- a boss is close within so many yards, and so many up or down (Moophisto's order, December 30, 2026: once for each boss, within 30 yards)
local EVERY = 0.25                      -- seconds between two names
local OWN = 120                         -- seconds until somebody of your own list is worth a second note
local WIDE, HIGH, PIC = 288, 56, 32
local STAY, GOES = 9, 0.8               -- seconds that the note stays, and that it takes to go
local LONG = 20                         -- the same for a rare creature, because nobody expects that one
local MOST = 12                         -- so many names one can have on the list

local Spotter = {}

BN.Spotter = Spotter

local listener = CreateFrame("Frame")
local objected = false
local seen = {}                         -- small name -> when: those of your own list that are close already
local run = {}                          -- the run through a dungeon: place, met = the bosses that there was a note for, dead = how many of them are dead
local turn, round = 0, 0
local note, now
local key                               -- the button for the key that targets the boss

listener:SetScript("OnEvent", function() objected = true end)

-- a function of its own, because the game can only say what it has stopped when it's called by its name
local function Ask(name)
  TargetUnit(name, true)
end

local function IsClose(name)
  local asked = UIParent:IsEventRegistered(EVENT)
  local report = MooHerd and MooHerd.reportFrame
  local writes = report and report:IsEventRegistered(EVENT)

  objected = false
  listener:RegisterEvent(EVENT)

  -- the game would answer with a window that offers to turn this addon off
  if asked then
    UIParent:UnregisterEvent(EVENT)
  end

  -- and the list for bug reports would take the answer for an error
  if writes then
    report:UnregisterEvent(EVENT)
  end

  local ok = pcall(Ask, name)

  if writes then
    report:RegisterEvent(EVENT)
  end

  if asked then
    UIParent:RegisterEvent(EVENT)
  end

  listener:UnregisterEvent(EVENT)

  return ok and (objected or lower(UnitName("target") or "") == lower(name))
end

Spotter.IsClose = IsClose

-- Is a boss close to you? Whoever has him as a target can say it, and otherwise his place, as far as it's known.
local function Near(name)
  local raid = GetNumRaidMembers()

  for index = -1, raid > 0 and raid or GetNumPartyMembers() do
    local unit = index == -1 and "target" or index == 0 and "mouseover" or (raid > 0 and "raid" or "party") .. index .. "target"

    -- that's 28 yards, and the game doesn't know any other number so close to 30
    if UnitExists(unit) and lower(UnitName(unit) or "") == lower(name) and CheckInteractDistance(unit, 4) then
      return true
    end
  end

  local x, y, z = BN.Over.World()
  local north, west, high = BN.Over.Place(name)

  if x and north and (x - north) ^ 2 + (y - west) ^ 2 <= RANGE ^ 2 and (not z or not high or abs(z - high) <= TALL) then
    -- his place is close. Now it only has to be sure that he's there, too.
    return IsClose(name)
  end

  return false
end

-- your own names: { "Hogger", ... }
function Spotter.Names()
  return BN.Under(BN.db, "scan")
end

-- the bosses in here that are alive
local function Bosses()
  local _, list = BN.BossList()
  local names = {}

  for _, boss in ipairs(BN.Aim.Here("scanwhere") and list or {}) do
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
  if UI.Moving(self) or MouseIsOver(self) then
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
  note = MooSkin.Night(CreateFrame("Button", "BullNecessitiesSpotter", UIParent))
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  -- a small one that comes by itself lies in front of all windows, and changes nothing about them
  note:SetFrameStrata("DIALOG")
  note:SetToplevel(true)
  UI.Sizable(note, "spotter", false)
  UI.Place(note, "spotter", 0, 210)
  UI.Drag(note, "spotter")
  MooSkin.Fill(UI.Soft(note, nil, 8), "ground", 0.94)
  UI.Edge(note, 0.5)
  note.sign = UI.Art(note, "Ratings", 12, -12, PIC, PIC)
  note.sign:SetTexCoord(0, 0.25, 0, 1)
  note.name = UI.Line(note, "GameFontNormalLarge", PIC + 24, -10, WIDE - PIC - 52)
  note.line = MooSkin.Ink(UI.Line(note, "GameFontHighlightSmall", PIC + 24, -32, WIDE - PIC - 52), "soft")
  -- the whole note is the button
  MooSkin.Fill(UI.Art(note, "Chevron", WIDE - 23, -22, 12, 12, "OVERLAY"), "gold")
  MooSkin.Fill(UI.Soft(note, "HIGHLIGHT", 8), "veil")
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

-- rare: it's a rare creature, see Rares.lua
local function Show(name, boss, rare)
  if not note then
    Build()
  end

  now = { name = name, left = rare and LONG or STAY }
  BN.Verbatim(note.name, name)
  note.line:SetText(rare and (InCombatLockdown() and (Key() and BN.Speak("Rare! Your key for it: %s", Key()) or "Rare! After the fight a click here targets it.") or "Rare! A click here targets it.") or InCombatLockdown() and (Key() and BN.Speak("Close to you. Your key for it: %s", Key()) or "Close to you. After the fight a click here targets him.") or "Close to you. A click here targets him.")
  note:SetAlpha(1)
  note:Show()
  PlaySound(boss and "MapPing" or "RaidWarning")
end

Spotter.Show = Show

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

Spotter.Prepare = Prepare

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

-- Is it still the same run? Another dungeon, a reset, or bosses that are alive again make it a new one, and then each of them counts once more.
local function SameRun()
  local place, list = BN.BossList()
  local dead = 0

  for _, boss in ipairs(list or {}) do
    dead = dead + (boss.dead and 1 or 0)
  end

  if place and (run.place ~= place or dead < run.dead) then
    run = { place = place, met = {}, dead = dead }
  elseif place then
    run.dead = dead
  end
end

local function Look()
  local own = Spotter.Names()

  -- switched off, or nowhere near a dungeon: nothing at all is done
  if not own[1] and not BN.Aim.Here("scanwhere") or UnitIsDeadOrGhost("player") or UnitOnTaxi("player") then
    return
  end

  SameRun()

  local bosses = Bosses()
  local count = #own

  round = round + 1

  if round % 8 == 1 then
    Prepare(bosses[1] and bosses or BN.Rares.Keys())
  end

  for _, name in ipairs(bosses) do
    if run.met and not run.met[lower(name)] and Near(name) then
      run.met[lower(name)] = true

      -- whoever has him as a target already doesn't need a note
      if lower(UnitName("target") or "") ~= lower(name) then
        Show(name, true)
        return
      end
    end
  end

  -- of your own names one after the other, and those from as far away as the game sees them
  for _ = 1, count do
    turn = turn % count + 1

    local name = own[turn]
    local at = seen[lower(name)]

    if not at or GetTime() - at > OWN then
      if lower(UnitName("target") or "") == lower(name) then
        -- you've found him yourself
        seen[lower(name)] = GetTime()
      elseif IsClose(name) then
        seen[lower(name)] = GetTime()
        Show(name)
      end

      return
    end
  end
end

BN.On("CHAT_MSG_SYSTEM", function(text)
  if INSTANCE_RESET_SUCCESS and match(text or "", BN.Pattern(INSTANCE_RESET_SUCCESS)) then
    run = {}
  end
end)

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
