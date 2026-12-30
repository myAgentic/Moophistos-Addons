-- Looking out for somebody by name: the NPC next to a Gift, a world boss, or whoever you type after "/fv find". An alert, and a button
-- that targets him, once he is close.
--
-- An addon can't ask the game who is around. It may not target anybody by name either, but the game only objects to that
-- when somebody with that name is close enough to be targeted. So an objection means he is here, dead or alive. That is how unitscan
-- finds rare monsters, too.

local NAME, FF = ...
local CreateFrame = MooSize.Frame

local abs, sin, pi = math.abs, math.sin, math.pi
local format, lower = string.format, string.lower

local EVENT = "ADDON_ACTION_FORBIDDEN"
local EVERY, AGAIN = 0.5, 4             -- seconds between two looks, and between two once he is close
local FAR = 300                         -- yards from the Gift from which he can't be close
local STAR = 1                          -- the mark over his head
local FLASH = 1.6                       -- seconds in which the edges of the screen light up twice

local wanted                            -- { name, spot, close, again, offered }: spot when he stands there, nil when it's anybody you
                                        -- asked for; close when he was there at the last look; offered when it's a boss that you came by
local objected
local listener, button, flash
local nextLook = 0

local function IsTarget(name)
  return lower(UnitName("target") or "") == lower(name)
end

local function IsClose(name)
  local asked = UIParent:IsEventRegistered(EVENT)

  objected = false
  listener:RegisterEvent(EVENT)

  -- the game would answer with a window that offers to turn this addon off
  if asked then
    UIParent:UnregisterEvent(EVENT)
  end

  TargetUnit(name, true)

  if asked then
    UIParent:RegisterEvent(EVENT)
  end

  listener:UnregisterEvent(EVENT)

  -- or the game allowed it, then he is targeted now
  return objected or IsTarget(name)
end

FF.IsClose = IsClose

-- for somebody you don't want to miss
local function Alert()
  if FF.db.sound then
    PlaySound("RaidWarning")
  end

  if not flash then
    flash = CreateFrame("Frame", nil, UIParent)
    flash:SetAllPoints()
    flash:SetFrameStrata("BACKGROUND")
    flash:SetScript("OnUpdate", function(self)
      local part = (GetTime() - self.from) / FLASH

      if part < 1 then
        self:SetAlpha(abs(sin(part * 2 * pi)))
      else
        self:Hide()
      end
    end)

    local picture = flash:CreateTexture(nil, "BACKGROUND")

    picture:SetTexture("Interface\\FullScreenTextures\\OutOfControl")
    picture:SetBlendMode("ADD")
    picture:SetAllPoints()
  end

  flash.from = GetTime()
  flash:SetAlpha(0)
  flash:Show()
end

local function Build()
  button = CreateFrame("Button", "FrostveilFinderTarget", UIParent, "SecureActionButtonTemplate")
  button:SetHeight(24)
  button:SetFrameStrata("HIGH")
  button:SetAttribute("type", "macro")
  button.text = MooSize.Text(button, "GameFontNormal")
  button.text:SetPoint("CENTER")
  FF.Background(button, 0.9)

  local lit = button:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(0.45, 0.78, 0.95, 0.2)
  lit:SetAllPoints()
end

-- A button that targets somebody is off limits for addons during a fight. Then this waits for the end of it.
local function Refresh()
  if InCombatLockdown() then
    return
  end

  if not (wanted and wanted.close) then
    if button then
      button:Hide()
    end

    return
  end

  if not button then
    Build()
  end

  button:SetAttribute("macrotext", "/cleartarget\n/targetexact " .. wanted.name)
  button.text:SetText("Target " .. wanted.name)
  button:SetWidth(button.text:GetStringWidth() + 24)
  button:ClearAllPoints()

  local x, y = FF.UnderArrow()

  button:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
  button:Show()
end

FF.MoveTarget = Refresh

local function Stop()
  wanted = nil
  Refresh()
end

function FF.Tracked()
  return wanted and not wanted.offered and wanted.name or nil
end

-- You came by a world boss, see Bosses.lua: the button for him, unless you are looking out for somebody else. Returns whether you
-- got it.
function FF.OfferTarget(place)
  if wanted then
    return false
  end

  wanted = { name = place.name, spot = place, offered = true, close = true, again = GetTime() + AGAIN, told = true }
  Refresh()
  Alert()
  FF.Say(InCombatLockdown() and "%s is close. The button to target him comes after the fight, and tells everybody whether he is alive."
    or "%s is close. Click the button to target him: everybody with the addon then knows whether he is alive.", place.name)

  return true
end

-- the arrow goes to the spot, and the addon looks out for the NPC next to it
function FF.Track(spot)
  local near = spot and FF.Nearby(spot)

  if not spot then
    FF.Say("the arrow has no target. /fv scan turns it on.")
    return
  end

  if not FF.Choose(spot, FF.target == spot) then
    return
  end

  if not near then
    Stop()
    FF.Say("I don't know anybody who stands near that one.")
    return
  end

  wanted, nextLook = { name = near.name, spot = spot }, 0
  Refresh()
  FF.Say("looking out for %s%s. You get a button to target that NPC once you're close.", near.name,
    spot.name and "" or near.yards <= 10 and ", right next to it" or format(", %d yd from it", near.yards + 0.5))
end

function FF.TrackCommand()
  if FF.Tracked() then
    FF.Say("no longer looking out for %s.", wanted.name)
    Stop()
  else
    FF.Track(FF.target)
  end
end

-- "/fv find hogger": anybody, wherever you go
function FF.FindCommand(name)
  local place = FF.PlaceNamed(lower(name))

  if name == "" and FF.Tracked() then
    FF.TrackCommand()
  elseif name == "" then
    FF.Say("type a name after it, like /fv find Hogger. World bosses need no command: the addon looks for the one of your zone all "
      .. "the time.")
  elseif place then
    FF.Track(place)
  else
    wanted, nextLook = { name = name }, 0
    Refresh()
    FF.Say("looking out for %s wherever you go. You get an alert and a button to target them once you're close. /fv find stops it.",
      name)
  end
end

-- whether the one next to that spot could be close
local function InReach(spot)
  local x, y, _, m = FF.Here()

  return x and m == spot.m and FF.Yards(spot, x, y) <= FAR
end

local function Look()
  local spot, now = wanted.spot, GetTime()

  nextLook = now + EVERY

  if wanted.offered then
    -- somebody else has told how it is with that boss
    if FF.BossKnown(spot) then
      Stop()
      return
    end
  elseif spot then
    -- opened, skipped, or the arrow has gone somewhere else
    if FF.target ~= spot and not FF.IsChosen(spot) then
      Stop()
      return
    end

    if not InReach(spot) then
      return
    end
  end

  if wanted.close and now < wanted.again then
    return
  end

  wanted.again = now + AGAIN

  local close = IsClose(wanted.name)

  -- where the game let the addon target him, that was all
  if not wanted then
    return
  end

  -- you went on without that boss
  if wanted.offered and not close then
    Stop()
  elseif close ~= (wanted.close or false) then
    wanted.close = close

    if close and not wanted.told then
      wanted.told = true

      if spot and not FF.IsBoss(spot) then
        FF.Sound()
      else
        Alert()
      end

      FF.Say(InCombatLockdown() and "%s is close. The button to target that NPC comes after the fight."
        or "%s is close. The button under the arrow targets that NPC.", wanted.name)
    end

    Refresh()
  end
end

local function OnEvent(_, event, addon)
  if event == EVENT then
    objected = objected or addon == NAME
  elseif event == "PLAYER_REGEN_ENABLED" then
    Refresh()
  elseif wanted and IsTarget(wanted.name) and not (wanted.spot and UnitIsPlayer("target")) then
    -- in a group the marks belong to everybody
    if GetNumPartyMembers() == 0 and GetNumRaidMembers() == 0 and GetRaidTargetIndex("target") ~= STAR then
      SetRaidTarget("target", STAR)
    end

    Stop()
  end
end

function FF.StartScan()
  listener = CreateFrame("Frame")
  listener:RegisterEvent("PLAYER_TARGET_CHANGED")
  listener:RegisterEvent("PLAYER_REGEN_ENABLED")
  listener:SetScript("OnEvent", OnEvent)
  listener:SetScript("OnUpdate", function()
    if wanted and GetTime() >= nextLook then
      Look()
    end
  end)
end
