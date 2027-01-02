-- The frames of MooUI: you, your target and its target, your focus, your pet, your group and up to four bosses. Each one is a button of the game's own kind, so it works in a fight: a click takes somebody
-- as your target, a right-click opens the game's menu for him, a Shift-click makes him your focus, and the game itself shows and hides it with the unit that it belongs to.
--
-- What's special for Ebonhold: the Torment and the prestige of players stand above their frames, health is written short because it gets into the billions, and an elite has horns.

local _, BN = ...
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua

local My = BN.MooUI
local floor, max, min = math.floor, math.max, math.min
local format, match = string.format, string.match

local QUICK, SLOW = 0.1, 0.3            -- seconds between two looks at numbers, and at those that the game doesn't tell anything about
local AWAY = 0.45                       -- how pale somebody is who's too far away
local LOW = 0.35                        -- so little health is left when your own bar gets loud
local GAP = 1.5

local units = {}                        -- all of those buttons
local by = {}                           -- a unit -> the buttons that show it
local stale = {}                        -- those whose effects have changed

My.units = units

-- How big each one is. power: the bar below the health. above: the name stands above it, and the numbers have the bar for themselves. flip: mirrored, because it's to the right of you.
-- auras: { harmful or helpful, how many in a row, how big, where, only yours }
local LOOKS = {
  player = { wide = 226, high = 39, power = 12, letters = 12, above = true, auras = { { "HARMFUL", 7, 22, "above" } }, badge = true, states = true },
  target = { wide = 226, high = 39, power = 12, letters = 12, above = true, flip = true, auras = { { "HARMFUL", 7, 24, "above" }, { "HELPFUL", 8, 19, "above" } }, badge = true, horns = true, threat = true },
  tot = { wide = 112, high = 24, power = 5, letters = 10, poll = true },
  focus = { wide = 150, high = 27, power = 6, letters = 11, above = true, auras = { { "HARMFUL", 6, 19, "above" } }, horns = true },
  pet = { wide = 112, high = 24, power = 5, letters = 10, mood = true },
  party = { wide = 156, high = 30, power = 6, letters = 11, above = true, auras = { { "HARMFUL", 4, 18, "beside" } }, badge = true, range = true, threat = true, lead = true },
  boss = { wide = 168, high = 28, power = 5, letters = 11, above = true, flip = true, auras = { { "HARMFUL", 5, 18, "left", true } }, horns = true },
}

-- the unit that a button shows right now: in a vehicle you're the one that you sit in, and the game's own buttons say so
local function Now(button)
  return SecureButton_GetModifiedUnit and SecureButton_GetModifiedUnit(button, "LeftButton") or button.unit
end

-- What it shows

-- Your own bar in a fight: a red light around it and a red veil on it come and go. Below 35% the bar is red anyway, so there only the light does it, twice as fast.
local BEAT, FAST = 1.4, 0.7             -- seconds from one glow to the next. Never three in a second or more: that's too much for some people's eyes.
local beat = 0

local function Burn(button)
  local burns = BN.opt.combatglow and not button.gone and UnitAffectingCombat("player") and true or false

  if button.burns ~= burns then
    button.burns = burns
    beat = 0

    if not burns then
      button.glow:SetAlpha(1)
    end
  end

  BN.UI.Show(button.glow, burns or button.loud)
  BN.UI.Show(button.veil, burns and not button.loud)
end

-- every frame, but only in a fight
local function Beat(button, elapsed)
  beat = (beat + elapsed / (button.loud and FAST or BEAT)) % 1

  local light = 0.5 - 0.5 * math.cos(beat * 2 * math.pi)

  button.glow:SetAlpha(0.3 + 0.7 * light)
  button.veil:SetAlpha(0.6 * light)
end

-- Your own health is low: a red bar, larger percents and a red light around it, because on a high Torment that's when one has to do something
local function Loud(button, low)
  if button.loud ~= low then
    button.loud = low
    My.Letters(button.part, button.look.letters + (low and 6 or 1))
  end

  Burn(button)
end

local function Health(button)
  local unit = button.shows
  local health, most = UnitHealth(unit) or 0, UnitHealthMax(unit) or 0
  local gone = not UnitIsConnected(unit) and "Offline" or UnitIsGhost(unit) and "Ghost" or UnitIsDead(unit) and "Dead" or nil

  if health == button.had and most == button.most and gone == button.gone then
    return
  end

  button.had, button.most, button.gone = health, most, gone
  most = max(1, most)

  local red, green, blue, one, two, three = My.HealthColor(unit, health / most)
  local amount, part = My.HealthWords(health, most)

  if button.look.states then
    local low = not gone and health / most < LOW

    if low then
      red, green, blue = 0.9, 0.16, 0.12
    end

    Loud(button, low)
  end

  button.health:SetMinMaxValues(0, most)
  button.health:SetValue(gone and 0 or min(health, most))
  button.health:SetStatusBarColor(red, green, blue)
  button.name:SetTextColor(one, two, three)

  if gone then
    amount, part = BN.Tongue(gone), ""
  end

  if button.value then
    button.value:SetText(amount)
  end

  button.part:SetText(not button.value and part == "" and gone and amount or part)
end

local function Power(button)
  local unit = button.shows
  local kind = UnitPowerType(unit) or 0
  local power, most = UnitPower(unit) or 0, UnitPowerMax(unit) or 0

  if power == button.power.had and most == button.power.most and kind == button.power.kind then
    return
  end

  button.power.had, button.power.most, button.power.kind = power, most, kind

  local color = My.POWERS[kind] or My.POWERS[0]

  button.power:SetMinMaxValues(0, max(1, most))
  button.power:SetValue(most > 0 and min(power, most) or 0)
  button.power:SetStatusBarColor(color[1], color[2], color[3])

  if button.amount then
    button.amount:SetText(most > 0 and (kind ~= 0 or power < most) and BN.Short(power) or "")
  end
end

local reached                           -- your own level, as the names show it now

-- "82", with a + for an elite, or nothing when he's as high as you. always: then, too, because on your own frame it's what one looks for
local function Level(unit, always)
  local level = UnitLevel(unit) or 0
  local kind = UnitClassification(unit)

  if level < 0 or kind == "worldboss" then
    return "??"
  elseif level == UnitLevel("player") and kind == "normal" and not always then
    return ""
  end

  return level .. (kind ~= "normal" and kind ~= "trivial" and "+" or "")
end

local function Name(button)
  local unit = button.shows
  local name = UnitName(unit) or ""
  local level = button.look.above and Level(unit, button.look.states) or ""

  -- the level comes first, so it's still there when a name is too long
  button.name:SetText(level ~= "" and format("|cffffdf9a%s|r %s", level, name) or name)

  if button.badge then
    local torment, prestige

    if UnitIsPlayer(unit) then
      torment, prestige = BN.Elvui.Standing(name, select(2, UnitClass(unit)))
    end

    local words = (prestige and "|cffffdf9a" .. prestige .. "|r" or "")
    local says = torment and torment > 0 and BN.TormentWord(torment) or ""

    -- Your Torment stands inside of the bar. The low bars of a group have room for it as long as there's no mark and no long number, and otherwise it's above.
    if button.look.power < 9 and says ~= "" and (GetRaidTargetIndex(unit) or My.Layout().texts == "full") then
      words, says = words .. (words ~= "" and " " or "") .. says, ""
    end

    button.torment:SetText(says)

    -- whom your target is after, in the color of his class. Nothing when that's you: then your target glows, or you're alone with it anyway.
    if button.look.threat and button.unit == "target" then
      button.victim = UnitCanAttack("player", unit) and UnitExists("targettarget") and not UnitIsUnit("targettarget", "player") and UnitName("targettarget") or nil

      if button.victim then
        local red, green, blue = My.ColorOf("targettarget")

        words = words .. (words ~= "" and " " or "") .. BN.Speak("hits %s", format("|cff%02x%02x%02x%s|r", red * 255, green * 255, blue * 255, button.victim))
      end
    end

    button.badge:SetText(words)
    button.name:SetWidth(button.look.wide - (words ~= "" and button.badge:GetStringWidth() + 8 or 0) - 4)
  end

  if button.horns then
    local kind = UnitClassification(unit)
    local boss, rare = kind == "worldboss" or (UnitLevel(unit) or 0) < 0, kind == "rare" or kind == "rareelite"
    local on = boss or rare or kind == "elite"

    for _, horn in ipairs(button.horns) do
      BN.UI.Show(horn, on)
      -- a boss has bigger ones, and a rare one's are silver
      horn:SetWidth(boss and 30 or 22)
      horn:SetHeight(boss and 30 or 22)
      horn:SetVertexColor(rare and 0.78 or 1, rare and 0.84 or boss and 0.72 or 1, rare and 0.95 or boss and 0.62 or 1)
    end
  end

  button.had = nil
end

-- the signs next to it: a raid mark, resting, in a fight, who leads the group, and who's after you
local function Signs(button)
  local unit = button.shows
  local mark = GetRaidTargetIndex(unit)

  if button.torment and button.look.power < 9 and button.marked ~= mark then
    button.marked = mark
    Name(button)
  end

  if mark then
    SetRaidTargetIconTexture(button.mark, mark)

    -- With all digits the number is so long that it reaches the middle. Then the percents aren't there, and their place is free.
    if button.look.above then
      local full = My.Layout().texts == "full"

      if button.mark.full ~= full then
        local far = button.look.flip and "LEFT" or "RIGHT"

        button.mark.full = full
        button.mark:ClearAllPoints()
        button.mark:SetPoint(full and far or "CENTER", button.health, full and far or "CENTER", full and (button.look.flip and 4 or -4) or 0, 0)
      end
    end
  end

  BN.UI.Show(button.mark, mark)

  if button.state then
    local fights, rests = UnitAffectingCombat("player"), IsResting()

    button.state:SetTexCoord(fights and 0.5 or 0, fights and 1 or 0.5, 0, fights and 0.49 or 0.42)
    BN.UI.Show(button.state, fights or rests)
    Burn(button)
  end

  if button.lead then
    BN.UI.Show(button.lead, UnitIsPartyLeader(unit))
  end

  if button.moodbar then
    local mood = BN.class == "HUNTER" and GetPetHappiness and GetPetHappiness() or nil
    local red, green = mood == 1 and 0.9 or 0.95, mood == 1 and 0.2 or 0.8

    button.moodbar:SetTexture(red, green, 0.2, 1)
    BN.UI.Show(button.moodbar, mood and mood < 3)
  end
end

-- Somebody attacks him, or in the case of your target: it attacks you. When you're alone without a pet it always does, so that says nothing.
local function Threat(button)
  local state

  if not button.look.threat then
    return
  elseif button.unit ~= "target" then
    state = UnitThreatSituation(button.shows)
  elseif GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 or UnitExists("pet") then
    state = UnitCanAttack("player", "target") and UnitThreatSituation("player", "target") or nil
  end

  state = state and state >= 2 and state or nil

  if state ~= button.hunted then
    button.hunted = state
    BN.UI.Show(button.glow, state)
    button.glow:SetVertexColor(1, state == 3 and 0.24 or 0.62, 0.12)
  end
end

-- Effects

-- the colors of what can be taken off somebody
local OFF = _G.DebuffTypeColor or { Magic = { r = 0.2, g = 0.6, b = 1 }, Curse = { r = 0.6, g = 0, b = 1 }, Disease = { r = 0.6, g = 0.4, b = 0 }, Poison = { r = 0, g = 0.6, b = 0 } }

local function EffectTip(icon)
  GameTooltip:SetOwner(icon, "ANCHOR_BOTTOMRIGHT")
  GameTooltip:SetUnitAura(icon.unit, icon.at, icon.filter)
  GameTooltip:Show()
end

local function Effect(button, row, index)
  local icon = My.Icon(button, row.size)

  icon:EnableMouse(true)
  icon:SetScript("OnEnter", EffectTip)
  icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
  icon.count = My.Words(icon, max(9, row.size * 0.42), "RIGHT")
  icon.count:SetPoint("BOTTOMRIGHT", 1, 0)
  icon.time = My.Words(icon, max(9, row.size * 0.46), "CENTER")
  icon.time:SetPoint("CENTER", 0, 0)
  icon.time:SetTextColor(1, 0.93, 0.66)

  local step = (index - 1) * (row.size + 3)
  local out = button.look.flip and -1 or 1
  local far = 5 + row.up

  if row.side == "above" then
    icon:SetPoint(out > 0 and "BOTTOMLEFT" or "BOTTOMRIGHT", button, out > 0 and "TOPLEFT" or "TOPRIGHT", step * out, far + (button.look.above and button.look.letters + 4 or 0))
  elseif row.side == "beside" then
    icon:SetPoint("LEFT", button, "RIGHT", 6 + step, 0)
  else
    icon:SetPoint("RIGHT", button, "LEFT", -6 - step, 0)
  end

  row[index] = icon

  return icon
end

local best = {}

-- yours come first, then those that can be taken off, then by how long they still last
local function Before(one, other)
  if one.mine ~= other.mine then
    return one.mine
  elseif (one.kind ~= nil) ~= (other.kind ~= nil) then
    return one.kind ~= nil
  end

  return one.ends < other.ends
end

local function Effects(button)
  local unit = button.shows
  -- what you have going on your target has a list of its own, so it isn't here a second time
  local listed = button.unit == "target" and My.Frame("effects") and not My.At("effects").off

  for _, row in ipairs(button.rows) do
    local count = 0

    for at = 1, 40 do
      local name, _, art, many, kind, long, ends, caster = UnitAura(unit, at, row.filter)

      if not name then
        break
      end

      local mine = caster == "player" or caster == "pet" or caster == "vehicle"

      if mine and not (listed and long and long > 0) or not mine and not row.mine then
        count = count + 1
        best[count] = best[count] or {}

        local one = best[count]

        one.at, one.art, one.many, one.kind, one.ends, one.mine = at, art, many or 0, kind, long and long > 0 and ends or 1e9, mine
      end
    end

    for at = #best, count + 1, -1 do
      best[at] = nil
    end

    if count > 1 then
      table.sort(best, Before)
    end

    for index = 1, row.most do
      local one, icon = best[index], row[index]

      if one then
        icon = icon or Effect(button, row, index)
        icon.unit, icon.at, icon.filter, icon.ends = unit, one.at, row.filter, one.ends
        My.Picture(icon.art, one.art)
        icon.art:SetDesaturated(row.filter == "HARMFUL" and not one.mine and button.unit ~= "player" and button.look ~= LOOKS.party)
        icon.count:SetText(one.many > 1 and one.many or "")

        local color = one.kind and OFF[one.kind]

        icon.Rim(color and color.r or 0, color and color.g or 0, color and color.b or 0)
        icon:Show()
      elseif icon then
        icon:Hide()
      end
    end
  end
end

-- the seconds on them
local function Tick(button)
  local now = GetTime()

  for _, row in ipairs(button.rows) do
    for index = 1, row.most do
      local icon = row[index]

      if icon and icon:IsShown() then
        local left = icon.ends - now

        icon.time:SetText(left < 60 and left > 0 and My.Left(left) or "")
      end
    end
  end
end

-- All of it

local function Follow(button)
  local unit = Now(button)

  if button.shows ~= unit then
    if button.shows and by[button.shows] then
      by[button.shows][button] = nil
    end

    button.shows = unit
    by[unit] = by[unit] or {}
    by[unit][button] = true
  end

  button.had, button.power.had, button.hunted = nil, nil, false
end

function My.Refresh(button)
  Follow(button)

  if not UnitExists(button.shows) then
    return
  end

  Name(button)
  Health(button)
  Power(button)
  Signs(button)
  Threat(button)
  Effects(button)
  Tick(button)
end

local function Each(unit, run)
  for button in pairs(by[unit] or {}) do
    if button:IsVisible() then
      run(button)
    end
  end
end

-- The game's own menus. They only know how to begin at the cursor or at a frame of the game.
local MENUS = { player = "PlayerFrameDropDown", target = "TargetFrameDropDown", focus = "FocusFrameDropDown", pet = "PetFrameDropDown" }

local function Menu(self)
  local menu = _G[MENUS[self.unit] or match(self.unit, "^party(%d)$") and "PartyMemberFrame" .. match(self.unit, "%d") .. "DropDown" or ""]

  if menu then
    ToggleDropDownMenu(1, nil, menu, "cursor")
  end
end

local function Enter(self)
  GameTooltip_SetDefaultAnchor(GameTooltip, self)
  GameTooltip:SetUnit(self.shows)
  GameTooltip:Show()
end

-- one of those buttons, for a unit
local function Make(parent, unit, look, name)
  local button = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")

  button.unit, button.look, button.shows = unit, look, nil
  button:SetWidth(look.wide)
  button:SetHeight(look.high)
  button:RegisterForClicks("AnyUp")
  button:SetAttribute("unit", unit)
  button:SetAttribute("*type1", "target")
  button:SetAttribute("*type2", "menu")
  button:SetAttribute("shift-type1", unit == "focus" and "macro" or "focus")

  if unit == "focus" then
    button:SetAttribute("shift-macrotext1", "/clearfocus")
  end

  if unit == "player" or unit == "pet" or match(unit, "^party") then
    button:SetAttribute("toggleForVehicle", true)
  end

  button.menu = Menu
  button:SetScript("OnEnter", Enter)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  button:SetScript("OnShow", My.Refresh)

  -- addons that cast with clicks on such frames find them here
  _G.ClickCastFrames = type(_G.ClickCastFrames) == "table" and _G.ClickCastFrames or {}
  _G.ClickCastFrames[button] = true

  button.glow = My.Glow(button, look.states and 14 or 8)
  button.health = My.Bar(button, look.wide, look.high - look.power - GAP)
  button.health:SetPoint("TOPLEFT")
  button.power = My.Bar(button, look.wide, look.power)
  button.power:SetPoint("BOTTOMLEFT")

  local top = CreateFrame("Frame", nil, button)

  top:SetAllPoints(button)
  top:SetFrameLevel(button.health:GetFrameLevel() + 3)
  button.top = top

  local near, far = look.flip and "RIGHT" or "LEFT", look.flip and "LEFT" or "RIGHT"    -- the side that begins, and the one that ends
  local out = look.flip and -1 or 1

  button.name = My.Words(top, look.letters, near)
  button.name:SetHeight(look.letters + 2)

  if look.above then
    button.name:SetPoint("BOTTOM" .. near, button, "TOP" .. near, 2 * out, 3)
    button.name:SetWidth(look.wide - 4)
    button.value = My.Words(top, look.letters - 1, near)
    button.value:SetPoint(near, button.health, near, 5 * out, 0)
    -- the percents are what one looks at, so they're bigger, and closer to the middle of the screen
    button.part = My.Words(top, look.letters + 1, far)
  else
    button.name:SetPoint(near, button.health, near, 5 * out, 0)
    button.name:SetWidth(look.wide * 0.66)
    button.part = My.Words(top, look.letters, far)
  end

  button.part:SetPoint(far, button.health, far, -5 * out, 0)

  if look.power >= 9 then
    button.amount = My.Words(top, 11, far)
    button.amount:SetPoint(far, button.power, far, -5 * out, 0.5)
  end

  if look.badge then
    button.badge = My.Words(top, look.letters - 1, far)
    button.badge:SetPoint("BOTTOM" .. far, button, "TOP" .. far, -2 * out, 3)
    button.torment = MooSkin.Ink(My.Words(top, look.letters - 1, look.power >= 9 and near or "CENTER"), "ink")

    if look.power >= 9 then
      button.torment:SetPoint(near, button.power, near, 5 * out, 0.5)
    else
      button.torment:SetPoint("CENTER", button.health)
    end
  end

  if look.horns then
    button.horns = {}

    for index = 1, 2 do
      local horn = top:CreateTexture(nil, "OVERLAY")

      horn:SetTexture(My.HORN)
      horn:SetPoint(index == 1 and "BOTTOMRIGHT" or "BOTTOMLEFT", button, index == 1 and "TOPLEFT" or "TOPRIGHT", index == 1 and 5 or -5, -7)

      if index == 2 then
        horn:SetTexCoord(1, 0, 0, 1)
      end

      button.horns[index] = horn
    end
  end

  button.mark = top:CreateTexture(nil, "OVERLAY")
  button.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
  button.mark:SetWidth(18)
  button.mark:SetHeight(18)
  -- in the middle of the bar, where nothing else is
  button.mark:SetPoint("CENTER", look.above and button.health or button, look.above and "CENTER" or "TOP", 0, 0)

  if look.states then
    button.state = top:CreateTexture(nil, "OVERLAY")
    button.state:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
    button.state:SetWidth(22)
    button.state:SetHeight(22)
    -- far enough out that it doesn't lie on your level
    button.state:SetPoint("CENTER", button, "TOPLEFT", -6, 0)
    -- laid over the ground and not added to it: on grass a red light that's added gets orange
    button.glow:SetBlendMode("BLEND")
    button.glow:SetVertexColor(1, 0.06, 0.04)
    button.veil = button.health:CreateTexture(nil, "OVERLAY")
    button.veil:SetAllPoints()
    button.veil:SetTexture(0.95, 0.08, 0.05, 1)
    button.veil:Hide()
  end

  if look.lead then
    button.lead = top:CreateTexture(nil, "OVERLAY")
    button.lead:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    button.lead:SetWidth(13)
    button.lead:SetHeight(13)
    button.lead:SetPoint("CENTER", button, "TOPLEFT", 0, 0)
  end

  if look.mood then
    button.moodbar = top:CreateTexture(nil, "OVERLAY")
    button.moodbar:SetWidth(3)
    button.moodbar:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
    button.moodbar:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
  end

  button.rows = {}

  local up = 0

  for index, one in ipairs(look.auras or {}) do
    button.rows[index] = { filter = one[1], most = one[2], size = one[3], side = one[4], mine = one[5], up = up }
    up = up + one[3] + 4
  end

  units[#units + 1] = button
  My.Refresh(button)

  return button
end

-- the button for one unit fills its piece
local function Single(unit)
  return function(piece, frame)
    piece.button = Make(frame, unit, LOOKS[piece.id], "MooUI_" .. piece.id .. "Button")
    piece.button:SetPoint("TOPLEFT")

    if unit ~= "player" then
      RegisterUnitWatch(piece.button)
    end
  end
end

-- and several of them stand below each other
local function Several(unit, count, gap)
  return function(piece, frame)
    piece.buttons = {}

    for index = 1, count do
      local button = Make(frame, unit .. index, LOOKS[piece.id], "MooUI_" .. piece.id .. "Button" .. index)

      button:SetPoint("TOPLEFT", 0, -(index - 1) * (LOOKS[piece.id].high + gap))
      piece.buttons[index] = button

      if unit ~= "party" then
        RegisterUnitWatch(button)
      end
    end

    if unit == "party" then
      -- in a raid Ebonhold's frames for one show everybody
      for index, button in ipairs(piece.buttons) do
        button.driver = format("[target=raid1,exists] hide; [target=party%d,exists] show; hide", index)
        RegisterStateDriver(button, "visibility", button.driver)
      end
    end
  end
end

local PARTYGAP, BOSSGAP = 24, 26

My.Piece({ id = "player", letter = "a", title = "You", group = "units",
  tip = "Your health and your power, your Torment in them, and above them your level, your name and your prestige. Below 35% it gets red. In a fight it glows red, and the tick for that is under Layouts.",
  wide = LOOKS.player.wide, high = LOOKS.player.high, make = Single("player"), stock = { "PlayerFrame" },
  paths = { "unitframe.player.enabled", "modules.unitframe_layers.enabled", "modules.personalresource.enabled" } })
My.Piece({ id = "target", letter = "b", title = "Your target", group = "units",
  tip = "The mirror image of yours. An elite has horns, and above it stands whom it hits when that isn't you.",
  wide = LOOKS.target.wide, high = LOOKS.target.high, make = Single("target"), stock = { "TargetFrame", "ComboFrame" },
  -- the name of whoever he's after stands above him, so Ebonhold's frame for that goes, too
  paths = { "unitframe.target.enabled", "unitframe.tot.enabled", "modules.combopoints.enabled" } })
My.Piece({ id = "tot", letter = "c", title = "Your target's target", group = "units",
  tip = "A small frame for whoever your target is after. The name stands above your target anyway, so this one is off at first.",
  wide = LOOKS.tot.wide, high = LOOKS.tot.high, make = Single("targettarget"), paths = { "unitframe.tot.enabled" } })
My.Piece({ id = "focus", letter = "d", title = "Your focus", group = "units",
  tip = "Somebody that you keep an eye on. A Shift-click on a frame makes him your focus.",
  wide = LOOKS.focus.wide, high = LOOKS.focus.high, make = Single("focus"), stock = { "FocusFrame" },
  paths = { "unitframe.focus.enabled", "unitframe.fot.enabled" } })
My.Piece({ id = "pet", letter = "e", title = "Your pet", group = "units",
  tip = "Its health and its power. When a hunter's pet isn't happy, its left edge has a color.",
  wide = LOOKS.pet.wide, high = LOOKS.pet.high, make = Single("pet"), stock = { "PetFrame" }, paths = { "unitframe.pet.enabled" } })
My.Piece({ id = "party", letter = "f", title = "Your group", group = "units",
  tip = "The others in your group, with their Torment. Whoever is attacked glows, and whoever is too far away is pale. In a raid Ebonhold's own frames show everybody.",
  wide = LOOKS.party.wide, high = 4 * LOOKS.party.high + 3 * PARTYGAP, make = Several("party", 4, PARTYGAP),
  stock = { "PartyMemberFrame1", "PartyMemberFrame2", "PartyMemberFrame3", "PartyMemberFrame4" }, paths = { "unitframe.party.enabled" } })
My.Piece({ id = "boss", letter = "g", title = "Bosses", group = "units",
  tip = "Up to four bosses of a fight, each with your effects on him.",
  wide = LOOKS.boss.wide, high = 4 * LOOKS.boss.high + 3 * BOSSGAP, make = Several("boss", 4, BOSSGAP),
  stock = { "Boss1TargetFrame", "Boss2TargetFrame", "Boss3TargetFrame", "Boss4TargetFrame" }, paths = { "unitframe.boss.enabled" } })

-- What the game tells

local TELLS = {
  UNIT_HEALTH = Health, UNIT_MAXHEALTH = Health, UNIT_MANA = Power, UNIT_RAGE = Power, UNIT_ENERGY = Power, UNIT_FOCUS = Power, UNIT_RUNIC_POWER = Power, UNIT_MAXMANA = Power, UNIT_MAXRAGE = Power,
  UNIT_MAXENERGY = Power, UNIT_MAXFOCUS = Power, UNIT_MAXRUNIC_POWER = Power, UNIT_DISPLAYPOWER = Power, UNIT_LEVEL = Name, UNIT_NAME_UPDATE = My.Refresh, UNIT_FACTION = My.Refresh,
  UNIT_CLASSIFICATION_CHANGED = Name, UNIT_THREAT_SITUATION_UPDATE = Threat, UNIT_HAPPINESS = Signs,
}

for event, run in pairs(TELLS) do
  BN.On(event, function(unit)
    if units[1] and unit then
      Each(unit, run)
    end
  end)
end

BN.On("UNIT_AURA", function(unit)
  for button in pairs(by[unit] or {}) do
    stale[button] = true
  end
end)

local function Everybody()
  for _, button in ipairs(units) do
    if button:IsVisible() then
      My.Refresh(button)
    end
  end
end

-- Another level of yours changes more than your own name: the others only show theirs when it isn't the same.
local function Levels()
  local level = UnitLevel("player")

  if level ~= reached then
    reached = level

    for _, button in ipairs(units) do
      if button:IsVisible() and UnitExists(button.shows) then
        Name(button)
      end
    end
  end
end

local function Marks()
  for _, button in ipairs(units) do
    if button:IsVisible() then
      Signs(button)
    end
  end
end

for event, unit in pairs({ PLAYER_TARGET_CHANGED = "target", PLAYER_FOCUS_CHANGED = "focus" }) do
  BN.On(event, function()
    if units[1] then
      for _, button in ipairs(units) do
        if (button.unit == unit or button.unit == unit .. "target") and button:IsVisible() then
          My.Refresh(button)
        end
      end
    end
  end)
end

for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PARTY_MEMBERS_CHANGED", "UNIT_PET", "UNIT_ENTERED_VEHICLE", "UNIT_EXITED_VEHICLE", "INSTANCE_ENCOUNTER_ENGAGE_UNIT" }) do
  BN.On(event, function()
    if units[1] then
      Everybody()
    end
  end)
end

for _, event in ipairs({ "RAID_TARGET_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "PARTY_LEADER_CHANGED" }) do
  BN.On(event, function()
    if units[1] then
      Marks()
    end
  end)
end

My.OnLayout(function()
  for _, button in ipairs(units) do
    button.had = nil
  end

  Everybody()
end)

-- And what it doesn't

local quick, slow = 0, 0

function My.UnitClock(elapsed)
  quick, slow = quick + elapsed, slow + elapsed

  local own = My.by.player and My.by.player.button

  if own and own.burns then
    Beat(own, elapsed)
  end

  if quick < QUICK then
    return
  end

  local later = slow >= SLOW

  quick, slow = 0, later and 0 or slow

  -- when the game says that you have a new level, UnitLevel can still be the old one
  if later then
    Levels()
  end

  for _, button in ipairs(units) do
    if button:IsVisible() and UnitExists(button.shows) then
      if stale[button] then
        stale[button] = nil
        Effects(button)
      end

      -- your own power changes without a word from the game, and nobody says anything about the target of your target
      if button.unit == "player" or button.unit == "target" then
        Power(button)
        Health(button)

        if later and button.unit == "target" then
          local other = UnitCanAttack("player", "target") and UnitExists("targettarget") and not UnitIsUnit("targettarget", "player") and UnitName("targettarget") or nil

          if other ~= button.victim then
            Name(button)
          end
        end
      elseif button.look.poll and later then
        if UnitName(button.shows) ~= button.who then
          button.who = UnitName(button.shows)
          My.Refresh(button)
        end

        Health(button)
        Power(button)
      end

      if later then
        Tick(button)
        Threat(button)

        -- the game can be a moment late with it
        if button.veil then
          Burn(button)
        end

        if button.look.range then
          button:SetAlpha((UnitInRange(button.shows) or not UnitIsConnected(button.shows)) and 1 or AWAY)
        end
      end
    end
  end
end
