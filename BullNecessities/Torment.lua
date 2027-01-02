-- Your Torment: reading it, and switching it with one click out of a list, at the top of the window, on the bar with the modules, and in Ebonhold's own windows
-- where there are only arrows. The list itself is in Ladder.lua. Ebonhold's addon talks to the server.
--
-- The server only lets you switch out in the world, out of a fight, and in an inn or a capital city, up to level 10 everywhere. Somewhere else your choice waits
-- until you're in an inn, and then it's announced, with a No.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local max, min = math.max, math.min
local format = string.format

local LAST = 255                        -- Torment CCLIV
local PATIENCE = 1200                   -- seconds that a choice waits for an inn
local AGAIN = 6                         -- seconds between two tries, and between two questions to the server
local ANYWHERE = 10                     -- up to this level it works everywhere
local DALARAN = 310                     -- its waystone: a city, so everything is close

local Torment = {}

BN.Torment = Torment

local waits                             -- what you've chosen for later: { tier, at }
local askedAt, triedAt = -AGAIN, -AGAIN

local function Service()
  local service = BN.Part("HardmodeService")

  return type(service) == "table" and type(service.GetCurrentDifficulty) == "function" and service or nil
end

function Torment.Ready()
  return Service() ~= nil and type(Service().SetDifficulty) == "function"
end

-- The tier that you're on: 1 is Normal, 2 is Torment I. nil while nobody knows, because after a /reload the server has to say it again.
function Torment.Now()
  local service = Service()

  if not service then
    return nil
  elseif service.IsDifficultyKnown and not BN.Call(service.IsDifficultyKnown) then
    if service.RequestHardmodeData and GetTime() - askedAt > AGAIN then
      askedAt = GetTime()
      BN.Call(service.RequestHardmodeData)
    end

    return nil
  end

  return tonumber((BN.Call(service.GetCurrentDifficulty))) or nil
end

-- Ebonhold's own table: what each level brings
local function Table()
  local levels = BN.Part("TormentTierData")

  return type(levels) == "table" and levels or {}
end

function Torment.Top()
  local count = #Table()

  return count > 1 and count or LAST
end

-- has no character of the account been level 80 yet?
local function Young()
  local run = _G.EbonholdPlayerRunData

  return type(run) == "table" and run.hasReachedMaxLevel == false
end

function Torment.Open(tier)
  local service = Service()

  if tier <= 1 or tier == Torment.Now() then
    return true
  elseif not service or Young() then
    return false
  end

  return not service.IsTierUnlocked or BN.Call(service.IsTierUnlocked, tier) and true or false
end

-- what it needs, for one that's closed
function Torment.Why(tier)
  local service = Service()

  if Torment.Open(tier) then
    return nil
  elseif Young() then
    return BN.Tongue("Torment opens once one of your characters is level 80.")
  end

  local needs = service and service.GetAchievementName and BN.Call(service.GetAchievementName, tier) or ""

  return needs ~= "" and BN.Speak("Not unlocked yet. It needs the achievement \"%s\".", needs) or BN.Tongue("Not unlocked yet.")
end

function Torment.Brings(tier)
  return MooLadder.Brings(tier, Table()[tier], BN.Tongue)
end

-- Why it doesn't work right now, or nil. The second one: an inn is all that's missing.
function Torment.Blocked()
  if IsInInstance() then
    return "You can't switch in a dungeon or raid."
  elseif UnitAffectingCombat("player") then
    return "You can't switch during a fight."
  elseif UnitIsDeadOrGhost("player") then
    return "You can't switch while you're dead."
  elseif UnitLevel("player") > ANYWHERE and not IsResting() then
    return "You can only switch in an inn or a capital city.", true
  end
end

-- a waystone next to an inn: Dalaran, or the one for the Spirit Healer
local function Inn()
  local stone = BN.StoneById(DALARAN)

  if stone and stone.open then
    return stone
  end

  local home, _, inn = BN.Home()

  return inn and home or nil
end

local function Switch(tier)
  triedAt, waits = GetTime(), nil
  BN.Call(Service().SetDifficulty, tier)
  BN.After(1, BN.Changed)
end

function Torment.Cancel(quiet)
  if waits then
    waits = nil
    BN.StopSoon("torment")

    if not quiet then
      BN.Say("Your Torment stays as it is.")
    end

    BN.Changed()
  end
end

-- what's waiting for an inn: a tier, or nil
function Torment.Waits()
  return waits and waits.tier
end

-- Your click in the list. At an inn it happens at once, and elsewhere as soon as you're in one.
function Torment.Pick(tier)
  if not Torment.Ready() then
    BN.Say("Ebonhold's own addon isn't loaded, so I can't switch your Torment.")
    return false
  elseif tier == Torment.Now() then
    Torment.Cancel()
    return true
  elseif tier < 1 or tier > Torment.Top() then
    BN.Say("There are the levels I to %s, and Normal.", MooLadder.Roman(Torment.Top() - 1))
    return false
  elseif not Torment.Open(tier) then
    BN.Say("%s: %s", MooLadder.Name(tier), Torment.Why(tier))
    return false
  end

  local why = Torment.Blocked()

  BN.StopSoon("torment")

  if why then
    waits = { tier = tier, at = GetTime() }
    BN.Say("%s I switch to %s as soon as you're in an inn.", BN.Tongue(why), MooLadder.Name(tier))
  else
    Switch(tier)
  end

  BN.Changed()

  return true
end

-- "/bull torment 30", "XXX" or "normal". Without a word it opens the list.
function Torment.Command(text)
  local tier = MooLadder.Read(text)

  if tier then
    Torment.Pick(tier)
  else
    BN.Say("You're on %s. /bull torment 30 switches to Torment XXX, /bull torment normal to Normal.", MooLadder.Name(Torment.Now()))
  end
end

-- The dungeon finder and the raid finder have a Torment of their own. In the first one somebody picks it once, and from then on every dungeon is on that one. The second one begins on Normal at
-- every login. Here both follow yours, up to XXX, which is as far as they go. One that you pick in their window yourself counts as long as that window is open, for the queue that you
-- start with it, and a minute after.

local BUSY = { queued = true, proposal = true, rolecheck = true, listed = true }  -- then it can't be changed
local SETTLES, RETRY = 4, 300           -- seconds for the server's answer, and until it's asked again after a no
local STAYS = 60                        -- seconds that your own pick outlives the window and the queue
local asked                             -- what the dungeon finder has been told: { tier, at, no = it doesn't want to }
local rows = {}                         -- dungeon, raid = the row with the arrows there: { wants, pick = what a click on an arrow does }
local own = {}                          -- dungeon, raid = what you've picked there yourself: { tier, since, at = it still counted then, yours = your own Torment at that moment }

local function Picked(kind, tier)
  own[kind] = tier ~= Torment.Now() and { tier = tier, since = GetTime(), at = GetTime(), yours = Torment.Now() } or nil
end

-- does your own pick still count?
local function Still(kind, busy)
  local one = own[kind]

  if not one then
    return
  elseif one.yours ~= Torment.Now() or GetTime() - one.at > STAYS then
    own[kind] = nil
  elseif busy or _G.LFDParentFrame and _G.LFDParentFrame:IsVisible() then
    one.at = GetTime()
  end
end

-- the tier that dungeons should be on, or nil when nobody knows, or you don't want that
function Torment.Goal()
  local now, _, most = Torment.Now(), BN.FinderLevel()

  if not BN.opt.findlevel or not now or not most then
    return nil
  end

  return max(1, min(own.dungeon and own.dungeon.tier or now, most))
end

-- is the finder on the right one, and do you know about it?
function Torment.Fits()
  return Torment.Goal() ~= nil and Torment.Goal() == BN.FinderLevel()
end

-- Tells the finder which one. Returns false as long as the answer isn't there, and true when it's right, or when it can't be changed.
function Torment.Fit()
  local goal = Torment.Goal()

  if not goal or Torment.Fits() or BUSY[GetLFGMode() or ""] then
    return true
  elseif own.dungeon then
    -- Ebonhold's window sends that one itself, as soon as you've stopped clicking
    return GetTime() - own.dungeon.since > SETTLES
  elseif asked and asked.tier == goal and GetTime() - asked.at < RETRY then
    return asked.no or GetTime() - asked.at > SETTLES
  end

  local send, number = BN.Part("sendToServer"), BN.Part("CS", "REQUEST_LFG_TORMENT_SET")

  if type(send) ~= "function" or not number then
    return true
  end

  asked = { tier = goal, at = GetTime() }
  BN.Call(send, number, tostring(goal))

  return false
end

-- The finder's answer: the tier that it's on now, or nil when it said no. What nobody has asked for in here has been picked by hand, in Ebonhold's window or in one of another addon.
function Torment.Told(tier)
  if not tier then
    if asked then
      asked.no = true
    end
  elseif asked and asked.tier == tier and GetTime() - asked.at < RETRY then
    asked = nil
  elseif not own.dungeon or own.dungeon.tier ~= tier then
    Picked("dungeon", tier)
  end
end

-- The raid finder's Torment is only a number in its own window, and it goes to the server with your click on Find Group. So it's picked there, the way an arrow would do it. While you wait for a
-- raid or are in one of the finder's, it stays: that number also says for which raid others are looked for.
local function FitRaids()
  local row, now = rows.raid, Torment.Now()

  if not row or not now or own.raid or not BN.opt.findlevel or (BN.RaidQueue() or 0) ~= 0 or not BN.Call(row.wants.CanStep) then
    return
  end

  local goal = max(1, min(now, tonumber((BN.Call(row.wants.ShiftMax))) or now, tonumber((BN.Call(row.wants.GetMax))) or now))

  if BN.Call(row.wants.GetCurrent) ~= goal then
    BN.Call(row.pick, goal)
  end
end

local function FitAll()
  Still("dungeon", BUSY[GetLFGMode() or ""])
  Still("raid", (BN.RaidQueue() or 0) ~= 0)

  if not IsInInstance() then
    Torment.Fit()
    FitRaids()
  end
end

-- the row in Ebonhold's own window for dungeons or raids: a click on its arrows, or in our list, is your own pick
local function Notice(parent, wants)
  local name = type(parent) == "table" and parent.GetName and parent:GetName() or ""
  local kind = string.find(name, "RaidFinder") and "raid" or string.find(name, "LFD") and "dungeon"

  if not kind or type(wants) ~= "table" or type(wants.OnSelect) ~= "function" then
    return
  end

  local pick = wants.OnSelect

  rows[kind] = { wants = wants, pick = pick }
  wants.OnSelect = function(tier, ...)
    -- one that isn't open to you can only be looked at. In the raid finder it stays there meanwhile.
    if kind == "raid" or not wants.IsLocked or not BN.Call(wants.IsLocked, tier) then
      Picked(kind, tier)
    end

    return pick(tier, ...)
  end
end

-- The list

local WANTS = {
  now = Torment.Now, top = Torment.Top, open = Torment.Open, why = Torment.Why, pick = Torment.Pick, tip = Torment.Brings, say = BN.Tongue,
  foot = function()
    local why, inn = Torment.Blocked()

    if waits then
      return BN.Speak("%s waits until you're in an inn. A click on your own level takes it back.", MooLadder.Name(waits.tier))
    end

    return BN.Tongue(inn and "Works in an inn or a city. Pick one, and it waits until you're there." or why or "One click switches. The way back is the same.")
  end,
  go = function()
    local _, inn = Torment.Blocked()
    local stone = inn and Inn()

    return stone and { BN.Tongue("Teleport"), function()
      BN.Say("To %s.", stone.name)
      BN.Go(stone)
    end } or nil
  end }

function Torment.OpenList(button)
  if Torment.Ready() then
    MooLadder.Open(button, WANTS)
  else
    BN.Say("Ebonhold's own addon isn't loaded, so I can't switch your Torment.")
  end
end

-- for the button at the top of the window: "Torment XXX", and what waits
function Torment.Words()
  local now = Torment.Now()

  if waits then
    return UI.EMBER .. BN.Tongue(MooLadder.Name(waits.tier)) .. "|r"
  end

  return now and BN.Tongue(MooLadder.Name(now)) or "Torment"
end

-- A button that shows your level and opens the list, like the other dropdowns. It paints itself again with everything else, see BN.View.
local buttons = {}

function Torment.Button(parent, x, y, width, height)
  local button = UI.Button(parent, "", x, y, width, function(self) Torment.OpenList(self) end, "quiet", height)

  button.label:SetJustifyH("LEFT")
  button.label:SetWidth(width - 20)
  -- its sign, for when there's no room for the word
  button.fire = MooSkin.Fill(UI.Flat(button, 14, 3, -(height - 16) / 2, 16, "OVERLAY"), "warn")
  button.fire:Hide()

  -- "Torment: XII" where that fits, and else the sign and "XII"
  function button:Say()
    local tier = waits and waits.tier or Torment.Now()
    local color, off = waits and UI.EMBER or "", waits and "|r" or ""
    local short = not tier and "-" or tier > 1 and MooLadder.Roman(tier - 1) or BN.Tongue("Normal")
    local words = color .. BN.Speak("Torment: %s", short) .. off

    self:Words(words)

    local whole = BN.FullWidth(self.label) <= width - 20

    if not whole then
      self:Words(color .. short .. off)
    end

    if self.whole ~= whole then
      self.whole = whole
      UI.Show(self.fire, not whole)
      self.label:ClearAllPoints()
      self.label:SetPoint("TOPLEFT", whole and 6 or 20, -(height - 11) / 2)
      self.label:SetWidth(width - (whole and 20 or 34))
    end
  end

  local arrow = UI.Art(button, "Down", width - 15, -(height - 9) / 2, 9, 9, "OVERLAY")

  MooSkin.Fill(arrow, "soft")
  UI.Tip(button, "Your Torment", function() return Torment.Tip() end)
  buttons[#buttons + 1] = button

  return button
end

-- "T30" for the small tab on the bar, "N" is Normal
function Torment.Short()
  local tier = waits and waits.tier or Torment.Now()

  return tier and (tier > 1 and "T" .. tier - 1 or "N") or "T?"
end

function Torment.Tip()
  local why, inn = Torment.Blocked()

  if waits then
    return BN.Speak("%s waits until you're in an inn. A click on your own level takes it back.", MooLadder.Name(waits.tier))
  end

  return BN.Tongue("Click: a list with all levels. Another click switches, in an inn or a city.") .. (why and "\n\n" .. UI.EMBER .. BN.Tongue(inn and "You aren't in an inn right now, so your choice waits until you are." or why)
    .. "|r" or "")
end

-- Ebonhold's own windows. Its Torment window, the dungeon finder and the raid finder have the same row: two arrows, and the name of the level between them. A click on the
-- name opens the list there, and what you pick is what an arrow would have done after many clicks.
local function Attach(frame, wants)
  local banner = type(frame) == "table" and frame.banner

  if not banner or not banner.GetWidth or type(wants) ~= "table" or type(wants.OnSelect) ~= "function" then
    return
  end

  local button = CreateFrame("Button", nil, frame)

  button:SetAllPoints(banner)
  button:SetFrameLevel(frame:GetFrameLevel() + 12)

  local lit = button:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.8, 0.5, 0.12)
  lit:SetAllPoints()

  local arrow = button:CreateTexture(nil, "OVERLAY")

  arrow:SetTexture(BN.ART .. "Down")
  arrow:SetWidth(12)
  arrow:SetHeight(12)
  arrow:SetPoint("RIGHT", -10, -1)
  arrow:SetVertexColor(1, 0.85, 0.5)

  local function Can()
    return not wants.CanStep or BN.Call(wants.CanStep) and true or false
  end

  button:SetScript("OnClick", function(self)
    if Can() then
      MooLadder.Open(self, {
        now = function() return frame.value end, top = wants.GetMax, say = BN.Tongue, tip = Torment.Brings,
        open = function(tier) return not wants.IsLocked or not wants.IsLocked(tier) end,
        why = function(tier) return Torment.Why(tier) or BN.Tongue("Not unlocked yet.") end,
        pick = function(tier) BN.Safe(wants.OnSelect, tier) end })
    end
  end)
  UI.Tip(button, "Pick your Torment", function()
    return BN.Tongue(Can() and "Click: a list with all levels, so that you don't have to go through them one by one." or "Not while you're in the queue.")
  end)
end

function Torment.Dress()
  local maker = BN.Part("TierSelector")

  if type(maker) ~= "table" or type(maker.Create) ~= "function" or maker.moo then
    return
  end

  local create = maker.Create

  maker.moo = true
  maker.Create = function(parent, wants, ...)
    BN.Safe(Notice, parent, wants)

    local frame = create(parent, wants, ...)

    BN.Safe(Attach, frame, wants)

    return frame
  end
end

-- as early as possible: the dungeon finder builds its row right after the login
Torment.Dress()

BN.Start(function()
  Torment.Dress()
  BN.View(function()
    for _, button in ipairs(buttons) do
      button:Say()
    end
  end)

  local before

  BN.Every(0.5, function()
    local now = Torment.Now()

    if now ~= before then
      before = now
      BN.Changed()
    end

    FitAll()

    if not waits then
      return
    elseif now == waits.tier or GetTime() - waits.at > PATIENCE then
      Torment.Cancel(true)
    elseif not Torment.Blocked() and not BN.HasSoon("torment") and GetTime() - triedAt > AGAIN then
      local tier = waits.tier

      BN.Soon({ key = "torment", text = format("Switching to %s", MooLadder.Name(tier)), why = "you've picked it on your way here", seconds = 3, can = function()
        local why = Torment.Blocked()

        return why == nil, why
      end, run = function() Switch(tier) end, stop = function() Torment.Cancel() end })
    end
  end)
end)
