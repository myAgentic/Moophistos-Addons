-- Moophisto's own panel for the run that's on (his order, January 2, 2027), in the place of Ebonhold's small window: your Torment, how often you've been brought back, the ashes and shards of this life, the contract
-- bonus up to 400%, what an offering pays right now, and the contract that runs. The first line in the list of its cog brings Ebonhold's back, and a cog at that one brings this one up again.
-- It only shows and asks. Nothing is picked, paid or broken in here without a click, and Ebonhold's own questions still come. RunWindow.lua puts Ebonhold's one away.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Healer, Torment = BN.UI, BN.Healer, BN.Torment
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format

local WIDE, IN = 236, 10                -- how wide it is, and what stays free at its sides
local HEAD, MONEY, BONUS, OFFER, DEAL, FOOT = 26, 24, 26, 16, 24, 4 -- how high its parts are
local DIM = 0.6                         -- how bright the cog is while the mouse is elsewhere
local SURE = 300                        -- seconds until it says how much comes in an hour
local GLOW = 4                          -- so long the bonus glows after it has grown
local LATE = 0.2                        -- the last fifth of a contract's time is red
local NAME = "ProjectEbonholdPlayerRunFrame"
local ICONS = "Interface\\Icons\\"
local ASH, SHARD = ICONS .. "inv_soulash", ICONS .. "inv_10_jewelcrafting3_soulcage_frost"

-- the dark tones of Skin.lua: it lies over the game's world, so it's always dark
local TONES = setmetatable({ pact = { 0.72, 0.58, 0.96 } }, { __index = MooSkin.TONES.dark })          -- it lies over the game, so it's always dark

local Run = {}

BN.RunPanel = Run

local window, cog
local shown = false
local seen = {}                         -- this session: ash, shard = at the last look, gotAsh, gotShard = what has come since, at = since when
local glows                             -- until when the bonus glows
local drawn                             -- the last bonus that was shown
local theirs = {}                       -- what Ebonhold had before this panel took its place: the button for the Torment, and where its numbers fly up

local function Code(name)
  local one = TONES[name]

  return format("|cff%02x%02x%02x", floor(one[1] * 255 + 0.5), floor(one[2] * 255 + 0.5), floor(one[3] * 255 + 0.5))
end

local function Paint(piece, name, alpha)
  piece:SetTexture(TONES[name][1], TONES[name][2], TONES[name][3], alpha or 1)
end

local function Percent(number)
  return "+" .. BN.Number(number) .. "%"
end

-- "260% of 400%", the first one bright and the rest quiet
local function Share(now, top)
  return BN.Speak("%s of %s", Code("ink") .. BN.Number(now) .. "%|r" .. Code("soft"), BN.Number(top) .. "%") .. "|r"
end

-- What there is to show

local function Reaper()
  local reaper = BN.Part("Reaper")

  return type(reaper) == "table" and reaper or {}
end

-- your own tier, and the one of the dungeon that you're in when that's another one
local function Tiers()
  local service = BN.Part("HardmodeService")

  return Torment.Now(), type(service) == "table" and tonumber((BN.Call(service.GetInstanceDifficulty))) or nil
end

local function Level(tier)
  return tier and BN.Tongue(BN.TormentName(tier)) or BN.Tongue("Torment")
end

-- How big the bonus is, and how big it can get. Ebonhold's list of contracts and its bar tell the same number, and one of them may be there earlier.
local function Bonus()
  local reaper = Reaper()
  local top = reaper.received and tonumber(reaper.cap) or 0

  return max(Healer.Bonus(), reaper.received and tonumber(reaper.gauge) or 0), top > 0 and top or BN.TOP_BONUS
end

-- what an offering pays right now: ashes and shards with the bonus
function Run.Pays()
  local run, bonus = BN.Run(), Bonus()

  return floor((tonumber(run.soulPoints) or 0) * (1 + bonus / 100) + 0.5), floor((tonumber(run.soulShards) or 0) * (1 + bonus / 100) + 0.5)
end

local function Done()
  local count = 0

  for _, one in ipairs(Healer.List()) do
    count = count + (one.state == 2 and 1 or 0)
  end

  return count
end

-- how many offerings there are in a week, or nil as long as Ebonhold hasn't said it
local function Most()
  return Healer.Ready() and tonumber(BN.Part("Contracts", "max")) or nil
end

-- what comes in an hour, by what has come since the login. nil in the first minutes.
function Run.Hourly(what)
  local long = seen.at and GetTime() - seen.at or 0

  return long >= SURE and (seen[what] or 0) / long * 3600 or nil
end

-- only what gets more counts: an offering or a new life takes everything away
local function Count()
  local run = BN.Run()
  local ash, shard = tonumber(run.soulPoints), tonumber(run.soulShards)

  if not ash then
    return
  end

  if seen.ash then
    seen.gotAsh = seen.gotAsh + max(0, ash - seen.ash)
    seen.gotShard = seen.gotShard + max(0, (shard or 0) - seen.shard)
  else
    seen.at, seen.gotAsh, seen.gotShard = GetTime(), 0, 0
  end

  seen.ash, seen.shard = ash, shard or 0
end

-- Does it take the place of Ebonhold's? Only when there's something to show, so nobody is ever left with an empty one.
function Run.Wanted()
  return BN.opt.ownrun and tonumber(BN.Run().soulPoints) ~= nil and true or false
end

function Run.Frame()
  return window
end

function Run.Cog()
  return cog
end

-- From one to the other

function Run.Off()
  BN.opt.ownrun, BN.opt.norun, BN.opt.runcog = false, false, true
  BN.Say("Ebonhold's own panel is back. The small cog at it brings Moophisto's one up again, or /bull run.")
  BN.Changed()
end

function Run.On()
  BN.opt.ownrun = true
  BN.Changed()
end

-- "/bull run": from one to the other. "on" and "off" say which.
function Run.Command(word)
  if word == "off" or word ~= "on" and BN.opt.ownrun then
    Run.Off()
  else
    Run.On()
    BN.Say("Moophisto's panel for your run is on your screen. The small cog on it has all choices, and Ebonhold's panel.")
  end
end

-- Ebonhold's big window with what each level brings
local function TheirTorment()
  local button = theirs.button or BN.Part("HardmodeButton")
  local click = type(button) == "table" and button.GetScript and button:GetScript("OnClick")

  if click then
    BN.Call(click, button, "LeftButton")
  else
    BN.Say("Ebonhold's own addon isn't loaded, so I can't open that.")
  end
end

local function Menu(owner)
  UI.Menu(owner, {
    { "theirs", "Ebonhold's window", "The small cog at that one brings this one back." },
    { "torment", "Ebonhold's Torment window", "The big one, with what each level brings." },
    { "runfold", BN.opt.runfold and "Open it again" or "Fold it up", "Only one line stays: your Torment, the ashes of this life and the bonus." },
    { "runlock", BN.opt.runlock and "Let it be moved" or "Lock it", "It stays where it is, and can't be dragged by mistake." },
    { "place", "Put it back in its place", "Where Ebonhold has its own one." },
    { "none", "No panel at all", "Neither this one nor Ebonhold's. /bull run brings this one back." },
  }, nil, 170)
end

local function Pick(what)
  if what == "theirs" then
    Run.Off()
  elseif what == "torment" then
    TheirTorment()
  elseif what == "place" then
    BN.SetPlace("run", nil)
    Run.Seat()
  elseif what == "none" then
    BN.opt.ownrun, BN.opt.norun = false, true
    BN.Say("No panel for your run any more. /bull run brings it back, or the settings.")
  else
    BN.opt[what] = not BN.opt[what]
  end

  BN.Changed()
end

-- The tooltips. They say all that Ebonhold's say, and some more.

local function Begin(owner, title)
  GameTooltip:SetOwner(owner, (window:GetCenter() or 0) * window:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
  GameTooltip:AddLine(title, 1, 0.83, 0.45)
end

local function Two(left, right, name)
  local one = TONES[name or "ink"]

  GameTooltip:AddDoubleLine(BN.Tongue(left), right, TONES.soft[1], TONES.soft[2], TONES.soft[3], one[1], one[2], one[3])
end

local function Say(text, name)
  local one = TONES[name or "soft"]

  GameTooltip:AddLine(BN.Tongue(text), one[1], one[2], one[3], 1)
end

local function End(text)
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(BN.Tongue(text), 0.5, 0.84, 1, 1)
  GameTooltip:Show()
end

-- what the next resurrection costs, and how many others may still give you
local function Costs()
  local run = BN.Run()
  local left, used = tonumber(run.countCanAcceptedRezs) or 0, tonumber(run.acceptedRezsUsed) or 0
  local can = run.paidRezAvailable and true or false

  Two("The next one costs", can and BN.Speak("%s ashes, %s shards", BN.Number(run.costNextReset or 0), BN.Number(run.costNextResetShards or 0)) or BN.Tongue("not enough ashes"), can and "warn" or "bad")
  Two("By other players", BN.Speak("%d of %d left", left, left + used))

  if BN.Ward.Known() then
    local ward = BN.Ward.Left()

    Two(BN.Ward.Name(), ward and BN.Clock(ward) or BN.Tongue("not on you"), ward and "good" or "warn")
  end
end

local function TormentTip(self)
  local own, inside = Tiers()
  local waits = Torment.Waits()

  Begin(self, Level(inside or own))

  if inside then
    Two("Your own Torment", Level(own))
    Say("This dungeon runs on the level that was picked in the dungeon finder. Yours is back when you leave.")
  elseif own == 1 then
    Say("No Torment: everything has its normal strength.")
  end

  if waits then
    Say(BN.Speak("%s waits until you're in an inn.", Level(waits)), "warn")
  end

  -- as long as you haven't paid for one there's no number for them on the panel, so it's here
  if (tonumber(BN.Run().paidRezsUsed) or 0) == 0 then
    GameTooltip:AddLine(" ")
    Say("Resurrections", "ink")
    Costs()
  end

  End("Click: pick another level. Right-click: more.")
end

local function DeathTip(self)
  Begin(self, BN.Tongue("Resurrections"))
  Two("Paid ones in this run", BN.Number(BN.Run().paidRezsUsed or 0))
  Costs()
  GameTooltip:AddLine(" ")
  Say("Each one that you pay costs more than the last. Everything starts over when you accept death.")
  End("Right-click: more.")
end

local function AshTip(self)
  local run, hourly = BN.Run(), Run.Hourly("gotAsh")
  local more = tonumber(run.soulPointsMultiplier)

  Begin(self, BN.Tongue("Soul Ashes"))
  Two("This run", BN.Number(run.soulPoints or 0))
  Two("This session", "+" .. BN.Number(seen.gotAsh or 0))

  if hourly then
    Two("In an hour", BN.Number(hourly))
  end

  if more then
    Two("Multiplier", Percent(more * 100), "good")
  end

  if (tonumber(run.catchupMultiplierPct) or 0) > 0 then
    Two("Until you've caught up with the last patches", Percent(run.catchupMultiplierPct), "good")
  end

  GameTooltip:AddLine(" ")
  Say("They're yours to spend after an offering to a Spirit Healer, or when you accept death. That also raises the level of your class. Achievements and Endless Harvest raise the multiplier.")
  End("Click: the skill tree. Right-click: more.")
end

local function ShardTip(self)
  local run = BN.Run()

  Begin(self, BN.Tongue("Soul Shards"))
  Two("This run", BN.Number(run.soulShards or 0))
  Two("This session", "+" .. BN.Number(seen.gotShard or 0))
  Two("Multiplier", Percent(run.soulShardsBonusPct or 0), "good")
  GameTooltip:AddLine(" ")
  Say("They come when every boss of a dungeon or raid is dead, and they're yours together with the ashes. Endless Harvest raises the multiplier.")
  End("Click: the skill tree. Right-click: more.")
end

-- the contract that you have: what it is, how far you are, how much time is left, and how much of the whole time that is
local function Contract()
  local one = Healer.Taken()

  if not one then
    return nil
  end

  local long, left = tonumber(one.duration) or 0, Healer.TimeLeft(one)

  return one, one.kind == 1 and format("%d/%d", one.progress or 0, one.required or 0) or "", left or long > 0 and long or nil, long > 0 and min(1, (left or long) / long) or nil, left ~= nil
end

local function BonusTip(self)
  local bonus, top = Bonus()
  local ashes, shards = Run.Pays()
  local reaper, most = Reaper(), Most()
  local one, count, left = Contract()
  local done = Done()

  Begin(self, BN.Tongue("The Reaper's Gaze"))
  Two("Contract bonus", BN.Speak("%s of %s", BN.Number(bonus) .. "%", BN.Number(top) .. "%"))
  Two("If you offer now", BN.Speak("%s ashes, %s shards", BN.Number(ashes), BN.Number(shards)))

  if most then
    Two("Offerings left this week", BN.Speak("%d of %d", (Healer.Offerings()), most), (Healer.Offerings()) == 0 and "bad")
  end

  GameTooltip:AddLine(" ")

  if one then
    Two(Healer.Name(one), Percent(one.bonus or 0), "good")

    if Healer.Outgrown(one) then
      Say(BN.Speak("It only counted up to level %d.", one.levelMax), "bad")
    elseif count ~= "" or left then
      Two("So far", count .. (left and (count ~= "" and "  " or "") .. BN.Clock(left) or ""))
    end
  else
    Say("No contract. A Spirit Healer at any graveyard has some.")
  end

  if done > 0 then
    Two("Contracts done in this run", tostring(done), "good")
  end

  if reaper.pact then
    Say("Pact of the Reaper: the bonus stays at its highest for the rest of this run.", "pact")
  end

  if reaper.hasEye then
    Say("You have the Eye of the Reaper.", "pact")
  elseif (tonumber(reaper.fragments) or 0) > 0 then
    Two("Fragments of the Eye", BN.Speak("%d of %d", reaper.fragments, tonumber(reaper.perEye) or 40))
  end

  if reaper.reaperAlive then
    Say(BN.Speak("The Reaper is here, on %s.", BN.Tongue(BN.TormentWord(tonumber(reaper.reaperTorment) or 0))), "bad")
  end

  GameTooltip:AddLine(" ")
  Say("Accepting death keeps your ashes, but not the bonus.")
  Say("When you die, this bonus and your contract are gone, unless you've won the siege of Wintergrasp in the last two hours.")
  End("Click: Moovelong, with all contracts. Right-click: more.")
end

-- Its pieces

local function Keep()
  local left, _, right, top = MooSize.Rect(window)

  if left then
    BN.SetPlace("run", { BN.Round(left), BN.Round(top) })
  end

  Run.Seat()
end

-- As long as nobody has moved it, it's where Ebonhold's is.
function Run.Seat()
  if not window or UI.Moving(window) then
    return
  end

  local at, k, other = BN.Place("run"), MooSize.K(window), _G[NAME]

  window:ClearAllPoints()

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local x, y = MooSize.Inside(at[1], at[2])

    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, y / k)
  elseif type(other) == "table" and other.GetRight and other:GetRight() then
    window:SetPoint("TOP", other, "TOP", 0, 0)
  else
    window:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -90 / k, -200 / k)
  end
end

local function Page(name, more)
  if BN.PageOpen(name) then
    BN.ClosePage(name)
  else
    PlaySound("igCharacterInfoTab")
    BN.OpenPage(name, more)
  end
end

-- the skill tree, ours or Ebonhold's, whichever you use
local function Ash()
  if BN.opt.ownash then
    Page("ash", "soul")
  else
    BN.Switch.Theirs("ash")
  end
end

-- a part of it that feels the mouse: it can be dragged by it, and a right-click has the menu
local function Part(parent, x, y, wide, high, tip, run)
  local part = CreateFrame("Button", nil, parent)

  part:SetPoint("TOPLEFT", x, y)
  part:SetWidth(wide)
  part:SetHeight(high)
  part:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Hold(part, window)
  part:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      Menu(window)
    elseif run then
      run(self)
    end
  end)
  part:SetScript("OnEnter", tip)
  part:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return part
end

local function Sign(parent, place, x, title, words, run)
  local button = CreateFrame("Button", nil, parent)

  button:SetWidth(16)
  button:SetHeight(16)
  button:SetPoint("TOPRIGHT", x, -5)
  button.sign = UI.Art(button, place, 2, -2, 12, 12, "OVERLAY")
  button.sign:SetVertexColor(0.86, 0.8, 0.74)
  UI.Tip(button, title, words)
  button:SetScript("OnClick", run)

  return button
end

-- a flat bar without a frame of its own
local function Gauge(parent, high)
  local gauge = { back = parent:CreateTexture(nil, "BORDER"), full = parent:CreateTexture(nil, "ARTWORK") }

  Paint(gauge.back, "sunk", 0.95)
  gauge.back:SetPoint("BOTTOMLEFT", 0, 3)
  gauge.back:SetPoint("BOTTOMRIGHT", 0, 3)
  gauge.back:SetHeight(high)
  gauge.full:SetPoint("BOTTOMLEFT", 0, 3)
  gauge.full:SetHeight(high)

  function gauge:Set(part, name)
    self.full:SetWidth(max(1, floor((WIDE - 2 * IN) * max(0, min(1, part)) + 0.5)))
    Paint(self.full, name)
    UI.Show(self.full, part > 0)
  end

  return gauge
end

local function Ink(label, name)
  label:SetTextColor(unpack(TONES[name]))
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesRun", UIParent)

  if _G.MooSkin and _G.MooSkin.Night then
    _G.MooSkin.Night(window)
  end

  window:SetFrameStrata("MEDIUM")
  window:SetWidth(WIDE)
  window:SetHeight(HEAD)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  MooSkin.Fill(UI.Soft(window, nil, 8), "ground", 0.88)
  UI.Edge(window)
  window.set = Pick
  window:SetScript("OnDragStart", function(self)
    GameTooltip:Hide()

    if not BN.opt.runlock then
      self.moving = true
      self:StartMoving()
    end
  end)
  window:SetScript("OnDragStop", function(self)
    if self.moving then
      self.moving = nil
      self:StopMovingOrSizing()
      Keep()
    end
  end)
  window:SetScript("OnHide", function(self) self:GetScript("OnDragStop")(self) end)
  window:SetScript("OnMouseUp", function(self, which)
    if which == "RightButton" then
      Menu(self)
    end
  end)

  -- the first line: your Torment, how often you've been brought back, and the signs
  local head = Part(window, IN - 4, -2, 126, HEAD - 2, TormentTip, function(self) Torment.OpenList(self) end)

  window.torment = head
  head.skull = UI.Icon(head, 4, -4, 16)
  head.skull:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
  head.skull:SetTexCoord(0, 1, 0, 1)
  head.words = UI.Line(head, "GameFontHighlight", 25, -5, 92)
  head.arrow = UI.Art(head, "Down", 0, -8, 8, 8, "OVERLAY")
  head.arrow:SetVertexColor(unpack(TONES.soft))
  -- what stays when it's folded up
  window.short = UI.Line(window, "GameFontHighlightSmall", 112, -8, WIDE - 112 - 28, "RIGHT")
  Ink(window.short, "soft")

  local deaths = Part(window, WIDE - 74, -2, 44, HEAD - 2, DeathTip)

  window.deaths = deaths
  deaths.sign = UI.Icon(deaths, 26, -4, 16)
  deaths.sign:SetTexture("Interface\\WorldMap\\Skull_64Grey")
  deaths.sign:SetTexCoord(0, 1, 0, 1)
  deaths.words = UI.Line(deaths, "GameFontHighlight", 0, -5, 23, "RIGHT")

  window.more = Sign(window, "Wheel", -6, "Your run, or Ebonhold's panel", "Click: go back to Ebonhold's panel, or choose how this one looks.", function() Menu(window) end)
  window.more:SetAlpha(DIM)

  local body = CreateFrame("Frame", nil, window)

  window.body = body
  body:SetPoint("TOPLEFT")
  body:SetPoint("BOTTOMRIGHT")

  -- what this life has brought
  local half = (WIDE - 2 * IN) / 2

  for index, one in ipairs({ { "ash", ASH, AshTip }, { "shard", SHARD, ShardTip } }) do
    local cell = Part(body, IN + (index - 1) * half, -HEAD, half, MONEY, one[3], Ash)

    cell.icon = UI.Icon(cell, 0, -3, 18)
    cell.icon:SetTexture(one[2])
    cell.words = UI.Line(cell, "GameFontHighlightSmall", 24, -6, half - 28)
    Ink(cell.words, "soft")
    window[one[1]] = cell
  end

  -- the bonus, and what an offering pays with it
  local bonus = Part(body, IN, -HEAD - MONEY, WIDE - 2 * IN, BONUS, BonusTip, function() Page("level") end)

  window.bonus = bonus
  bonus.name = UI.Line(bonus, "GameFontHighlightSmall", 0, -4, 110)
  bonus.words = UI.Line(bonus, "GameFontHighlightSmall", 110, -4, WIDE - 2 * IN - 110, "RIGHT")
  bonus.gauge = Gauge(bonus, 6)
  Ink(bonus.name, "soft")

  local eye = CreateFrame("Button", nil, bonus)

  window.eye = eye
  eye:SetWidth(16)
  eye:SetHeight(16)
  eye:SetPoint("TOPLEFT", 92, -1)
  eye.icon = UI.Icon(eye, 0, 0, 16)
  eye.icon:SetTexture(ICONS .. "INV_Misc_Eye_01")
  UI.Tip(eye, "Eye of the Reaper", "Click: break it, after Ebonhold has asked you once more. It calls the Reaper here, on your Torment. His Harvest kills for good. When he falls, your bonus stays at its highest for the rest of this run.")
  eye:SetScript("OnClick", function() BN.Call(BN.Part("Reaper", "AskSummon")) end)

  local offer = Part(body, IN, 0, WIDE - 2 * IN, OFFER, BonusTip, function() Page("level") end)

  window.offer = offer
  offer.name = UI.Line(offer, "GameFontHighlightSmall", 0, -2, 110)
  -- that's the number to decide by, so it's the large one
  offer.words = UI.Line(offer, "GameFontHighlight", 90, 0, WIDE - 2 * IN - 90, "RIGHT")
  Ink(offer.words, "ink")
  Ink(offer.name, "soft")

  -- the contract that runs, or something that you have to know
  local deal = Part(body, IN, 0, WIDE - 2 * IN, DEAL, BonusTip, function() Page("level") end)

  window.deal = deal
  deal.name = UI.Line(deal, "GameFontHighlightSmall", 0, -3, 130)
  deal.words = UI.Line(deal, "GameFontHighlightSmall", 130, -3, WIDE - 2 * IN - 130, "RIGHT")
  deal.gauge = Gauge(deal, 4)
end

-- the whole number as long as there's room for it
local function Number(label, number, most)
  label:SetText(BN.Number(number))

  if label:GetStringWidth() > most then
    label:SetText(BN.Short(number))
  end
end

-- Puts everything at its place

local function DrawHead(folded)
  local own, inside = Tiers()
  local waits, head, run = Torment.Waits(), window.torment, BN.Run()
  local tier = inside or own

  head.words:SetWidth(200)
  head.words:SetText(Level(waits or tier))
  Ink(head.words, waits and "warn" or Reaper().reaperAlive and "bad" or "ink")

  local wide = min(92, ceil(head.words:GetStringWidth()) + 2)

  head.words:SetWidth(wide)
  head.arrow:ClearAllPoints()
  head.arrow:SetPoint("TOPLEFT", 25 + wide + 4, -8)
  window.deaths.words:SetText(BN.Number(run.paidRezsUsed or 0))
  Ink(window.deaths.words, run.paidRezAvailable and "ink" or "soft")
  UI.Show(window.deaths, not folded and (tonumber(run.paidRezsUsed) or 0) > 0)
  UI.Show(window.short, folded)

  if folded then
    window.short:SetText(format("%s, %s%s%%|r", BN.Short(run.soulPoints or 0), Code("ink"), BN.Number((Bonus()))))
  end
end

local function DrawOffer(y)
  local bonus = Bonus()
  local left, offer = Healer.Offerings(), window.offer
  local on = bonus > 0 and not Reaper().harvested

  UI.Show(offer, on)

  if not on then
    return y
  end

  offer:SetPoint("TOPLEFT", IN, -y)

  if Most() and left == 0 then
    offer.name:SetText("No offering left this week")
    offer.name:SetWidth(WIDE - 2 * IN)
    offer.words:SetText("")
  else
    local ashes, shards = Run.Pays()

    offer.name:SetWidth(90)
    offer.name:SetText("If you offer now")
    offer.words:SetText(format("|T%s:12:12|t %s", ASH, BN.Short(ashes)) .. (shards > 0 and format("  |T%s:12:12|t %s", SHARD, BN.Short(shards)) or ""))
  end

  Ink(offer.name, Most() and left == 0 and "warn" or "soft")

  return y + OFFER
end

local function DrawDeal(y)
  local deal, reaper = window.deal, Reaper()
  local one, count, left, part, runs = Contract()
  local words = reaper.harvested and "Soul harvested: you can only accept death" or not one and reaper.reaperAlive and BN.Speak("The Reaper is here, on %s.", BN.Tongue(BN.TormentWord(tonumber(reaper.reaperTorment) or 0))) or nil

  UI.Show(deal, words or one)

  if not words and not one then
    return y
  end

  deal:SetPoint("TOPLEFT", IN, -y)
  -- how many are dead, and without a count how much time is left
  local need = one and one.kind == 1 and tonumber(one.required) or 0
  local kills = need > 0 and min(1, (tonumber(one.progress) or 0) / need) or nil

  UI.Show(deal.gauge.back, not words and (kills or part))

  if words then
    deal.name:SetWidth(WIDE - 2 * IN)
    deal.name:SetText(words)
    deal.words:SetText("")
    Ink(deal.name, "bad")
    deal.gauge:Set(0, "bad")

    return y + OFFER
  end

  local old = Healer.Outgrown(one)
  local late = runs and part and part <= LATE
  local right = old and Code("bad") .. BN.Tongue("too high for it") .. "|r" or count .. (left and (count ~= "" and "  " or "") .. Code(late and "bad" or runs and "gold" or "soft") .. BN.Clock(left) .. "|r" or "")

  deal.words:SetWidth(200)
  deal.words:SetText(right)

  -- the name gets all the room that the numbers leave
  local wide = min(140, ceil(deal.words:GetStringWidth()) + 2)

  deal.words:SetWidth(wide)
  deal.words:ClearAllPoints()
  deal.words:SetPoint("TOPRIGHT", 0, -3)
  deal.name:SetWidth(WIDE - 2 * IN - wide - 6)
  deal.name:SetText(Healer.Name(one, true))
  Ink(deal.name, "ink")
  deal.gauge:Set(kills or part or 0, (kills or not runs) and "soft" or late and "bad" or "gold")

  return y + ((kills or part) and DEAL or OFFER)
end

function Run.Draw()
  local folded = BN.opt.runfold and true or false
  local k = BN.opt.barsize / 100

  if window:GetScale() ~= k then
    window:SetScale(k)
    Run.Seat()
  end

  DrawHead(folded)
  UI.Show(window.body, not folded)

  if folded then
    window:SetHeight(HEAD)

    return
  end

  local run, reaper = BN.Run(), Reaper()
  local bonus, top = Bonus()

  Number(window.ash.words, run.soulPoints or 0, 82)
  Number(window.shard.words, run.soulShards or 0, 82)
  window.bonus.name:SetText("Contract bonus")
  window.bonus.words:SetText(Share(bonus, top))
  window.bonus.gauge:Set(bonus / top, reaper.pact and "pact" or "soft")
  UI.Show(window.eye, reaper.hasEye)

  if drawn and bonus > drawn then
    glows = GetTime() + GLOW
    UI.Pulse(window.bonus.gauge.full, true, 0.7, 1)
  end

  drawn = bonus
  window:SetHeight(DrawDeal(DrawOffer(HEAD + MONEY + BONUS)) + FOOT)
end

-- Ebonhold lets the ashes that you get fly up beside its own number, and its note about a new level of Torment points at its own button. While this panel is there they come here: otherwise the first ones would
-- be in the middle of the screen, and the other one would point at nothing.
local function Lend(on)
  local ui, all = BN.Part("PlayerRunUI"), _G.ProjectEbonhold

  if on == (theirs.on or false) or type(ui) ~= "table" or type(all) ~= "table" then
    return
  end

  theirs.on = on

  if on then
    theirs.button, all.HardmodeButton = all.HardmodeButton, window.torment
  elseif all.HardmodeButton == window.torment then
    all.HardmodeButton = theirs.button
  end

  if not theirs.hooked and type(ui.GetUIElements) == "function" then
    local own = ui.GetUIElements

    theirs.hooked = true
    ui.GetUIElements = function(...)
      if not theirs.on then
        return own(...)
      end

      return not BN.opt.runfold and { soulPointsText = window.ash.words, soulShardsText = window.shard.words } or {}
    end
  end
end

-- The cog at Ebonhold's panel: one click, and this one is back. A right-click puts the cog away.
local function Cog()
  local other = _G[NAME]
  local on = not BN.opt.ownrun and BN.opt.runcog and type(other) == "table" and other.IsVisible and other:IsVisible() and true or false

  if on and not cog then
    cog = Sign(UIParent, "Wheel", 0, "Moophisto's panel instead", "Click: Moophisto's panel for your run takes the place of this one. Right-click: this cog goes away. /bull run brings that panel back, too.", function(_, which)
      GameTooltip:Hide()

      if which == "RightButton" then
        BN.opt.runcog = false
        BN.Changed()
      else
        Run.On()
      end
    end)
    cog:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cog:SetFrameStrata("MEDIUM")
    cog:SetAlpha(DIM)
    cog:HookScript("OnEnter", function(self) self:SetAlpha(1) end)
    cog:HookScript("OnLeave", function(self) self:SetAlpha(DIM) end)
  end

  if on then
    cog:ClearAllPoints()
    cog:SetPoint("TOPLEFT", other, "TOPRIGHT", -14, -2)
  end

  if cog then
    UI.Show(cog, on)
  end
end

local function Refresh()
  -- Ebonhold's one goes first, and in a fight it can't. Then the one that's there stays until the fight is over, so there are never two and never none.
  local ready = BN.RunWindow()
  local on = ready and Run.Wanted() or shown and not ready

  if on and not window then
    Build()
    Run.Seat()
  end

  if window then
    if on ~= shown then
      shown = on
      UI.Show(window, on)
      Lend(on)

      if on then
        drawn = nil
        Run.Seat()
      end
    end

    if on then
      Run.Draw()
    end
  end

  Cog()
end

Run.Refresh = Refresh

BN.Start(function()
  -- whoever had put Ebonhold's away before this one came wanted none at all
  if not BN.db.knowsRun then
    BN.db.knowsRun = true
    BN.opt.ownrun = not BN.opt.norun
  end

  BN.View(Refresh)
  BN.Every(1, function()
    Count()

    if glows and GetTime() > glows then
      glows = nil
      UI.Pulse(window.bonus.gauge.full, false)
    end

    Refresh()
  end)
end)
