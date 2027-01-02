-- Wintergrasp: when the next battle begins, whether one can sign up, how it is with the queue, and the people who take you in: one in Dalaran and one in every large city of your side. The game
-- tells the time to everybody, wherever he is, as long as the server has said it once. On Ebonhold the siege is worth it: whoever wins it keeps his contract bonus for two hours, even when he dies.
-- PageSiege.lua shows it, and the bar with your ashes can have the time, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor, max = math.ceil, math.floor, math.max
local format = string.format

local LEVEL = 75                        -- nobody is let in below that
local EARLY = 900                       -- seconds before a battle from which on one can sign up
local LONG = 1800                       -- and the longest that a battle takes
local SIGN = "Interface\\Icons\\INV_Misc_Bomb_05"

-- Who signs you up, from AzerothCore's database (https://github.com/azerothcore/azerothcore-wotlk, GPL-2.0): { name, continent, x, y, height, city, the city's map }
local PEOPLE = {
  Alliance = {
    { "Arcanist Braedin", 571, 5688.8, 775.7, 648.4, "Dalaran", "Dalaran" }, { "Arcanist Paharin", 0, -8383, 275.8, 120.9, "Stormwind City", "Stormwind" },
    { "Arcanist Laniria", 0, -5045.8, -1266.4, 510.3, "Ironforge", "Ironforge" }, { "Arcanist Dulial", 1, 9975.1, 2330.3, 1330.9, "Darnassus", "Darnassus" },
    { "Arcanist Nazalia", 530, -3989.8, -11355.1, -122.6, "The Exodar", "TheExodar" }, { "Arcanist Iramhir", 530, -1758.1, 5268.3, -40.2, "Shattrath City", "ShattrathCity" },
  },
  Horde = {
    { "Magister Surdiel", 571, 5925.7, 573.6, 661.2, "Dalaran", "Dalaran" }, { "Magister Savarin", 1, 1980.6, -4786.5, 56.1, "Orgrimmar", "Ogrimmar" },
    { "Magister Dalhyr", 1, -1388.2, -104.3, 159, "Thunder Bluff", "ThunderBluff" }, { "Magistrix Erembria", 0, 1333.6, 321, -63.6, "Undercity", "Undercity" },
    { "Magistrix Caradess", 530, 9855.4, -7578, 20.6, "Silvermoon City", "SilvermoonCity" }, { "Magistrix Aldessia", 530, -1977.8, 5267.6, -41.7, "Shattrath City", "ShattrathCity" },
  },
}

local Siege = { SIGN = SIGN, EARLY = EARLY, LONG = LONG, LEVEL = LEVEL }

BN.Siege = Siege

-- the next battle, in seconds of time(): kept for all of your characters, because the game only says it a while after the login
local function Book()
  BN.db.siege = type(BN.db.siege) == "table" and BN.db.siege or {}

  return BN.db.siege
end

-- { wait = seconds until the next battle, on = it's being fought, since = so many seconds already, open = one can sign up, queue = "queued" or "confirm", left = seconds to say yes }, or all of it empty
-- as long as nobody has said when it is
function Siege.State()
  local wait = _G.GetWintergraspWaitTime and tonumber((BN.Call(_G.GetWintergraspWaitTime)))
  local book, now, state = Book(), time(), {}

  if wait and wait > 0 then
    book.at = now + floor(wait)
    state.wait = wait
  elseif tonumber(book.at) and book.at > now then
    state.wait = book.at - now
  elseif tonumber(book.at) and now - book.at < LONG then
    -- the time has run out, so it has begun
    state.on, state.since = true, now - book.at
  end

  local status, left = nil, nil

  if _G.GetWorldPVPQueueStatus then
    local ok, one, _, _, four = pcall(_G.GetWorldPVPQueueStatus, 1)

    if ok and (one == "queued" or one == "confirm") then
      status, left = one, tonumber(four)
    end
  end

  state.queue, state.left = status, left
  state.open = _G.CanQueueForWintergrasp and BN.Call(_G.CanQueueForWintergrasp) and true or state.on or state.wait ~= nil and state.wait <= EARLY or false

  return state
end

-- who signs up your side, the one in Dalaran first
function Siege.People()
  return PEOPLE[UnitFactionGroup("player") or "Horde"] or PEOPLE.Horde
end

-- the one that's closest to where you are, counted with the way there
function Siege.Nearest()
  local best, least = Siege.People()[1], nil

  for _, one in ipairs(Siege.People()) do
    local far = BN.Far(Siege.Spot(one))

    if far and (not least or far < least) then
      best, least = one, far
    end
  end

  -- further away than a walk through the city Dalaran is quicker, there's a waystone
  return least and least < 600 and best or Siege.People()[1]
end

-- all of them, the nearest one first
function Siege.Near()
  local first = Siege.Nearest()
  local list = { first }

  for _, one in ipairs(Siege.People()) do
    list[#list + 1] = one ~= first and one or nil
  end

  return list
end

function Siege.Spot(one)
  return { map = one[2], x = one[3], y = one[4], z = one[5], reach = 8 }
end

-- Moophisto leads you to one of them
local led                               -- the one that he leads you to

function Siege.Go(one)
  one = one or Siege.Nearest()
  led = BN.Speak("Sign up at %s", one[1])
  BN.Lead.Begin(Siege.Spot(one), led)
  BN.Say("Moophisto leads you to %s in %s. Talk to that mage, and you're in the queue for Wintergrasp.", one[1], one[6])
end

-- is he on the way to one of them right now?
function Siege.Leads()
  local now = led and BN.Lead.Show()

  return now and now.title == led or false
end

-- does anybody know how it stands? Without that there's nothing to show in a small place.
function Siege.Known()
  local state = Siege.State()

  return (state.queue or state.on or state.wait or state.open) and true or false
end

-- When it is, in a few letters for the bar: "1h 12m", "12m", "now", "queued"
function Siege.Short()
  local state = Siege.State()

  if state.queue then
    return BN.Tongue(state.queue == "confirm" and "join!" or "queued")
  elseif state.on then
    return BN.Tongue("now")
  elseif not state.wait then
    return BN.Tongue(state.open and "now" or "not known yet")
  end

  local minutes = max(1, ceil(state.wait / 60))

  return minutes >= 60 and format("%dh %02dm", floor(minutes / 60), minutes % 60) or format("%dm", minutes)
end

-- how it stands, in a sentence
function Siege.Words()
  local state = Siege.State()

  if state.queue == "confirm" then
    return "You're called into the battle. Say yes in the game's window."
  elseif state.queue then
    return state.on and "You're in the queue. The game calls you as soon as there's room." or "You're in the queue. The game calls you when it begins."
  elseif state.on then
    return "It's being fought right now, and you can still sign up."
  elseif state.open then
    return "You can sign up now."
  elseif state.wait then
    return "You can sign up from about 15 minutes before it begins."
  end

  return "The server hasn't said yet when the next one begins. It tells you in Northrend at the latest."
end

-- a question a while before each battle, for whoever may go in there

local called                            -- the battle that it has already asked about

local function Ask()
  local state = Siege.State()

  if not BN.opt.siegecall or UnitLevel("player") < LEVEL or not state.wait or state.wait > EARLY or state.wait < 60 or state.queue then
    return
  end

  local at = floor((time() + state.wait) / 600 + 0.5)

  -- not in a dungeon, not in a fight, and not to somebody who's being led somewhere
  if called == at or IsInInstance() or UnitAffectingCombat("player") or UnitIsDeadOrGhost("player") or BN.Traveling() or BN.Finder.On() then
    return
  end

  called = at

  local one = Siege.Nearest()

  BN.Soon({ key = "siege", click = true, lazy = 30, text = "Wintergrasp soon: sign up?", why = BN.Speak("begins in %s, sign up at %s in %s", BN.Clock(state.wait), one[1], one[6]),
    more = BN.Tongue("When you win it and the Reaper falls at its end, your contract bonus stays with you for two hours, even when you die. Dying in there costs nothing."), run = function() Siege.Go(one) end, stop = function() end,
    later = { "Not now", "It asks again before the next battle." }, never = function()
      BN.opt.siegecall = false
      BN.Say("I don't ask about Wintergrasp any more. The page Wintergrasp has a tick for it, /bull siege opens it.")
      BN.Changed()
    end })
end

-- The people on the map of their city, with crossed swords. A click sends Moophisto there.
local pins = {}

local function Pin()
  local pin = CreateFrame("Button", nil, WorldMapButton)

  pin:SetWidth(22)
  pin:SetHeight(22)
  pin:SetFrameLevel(WorldMapButton:GetFrameLevel() + 16)
  UI.Fill(pin, 0.95, 0.72, 0.28, 1)

  local art = pin:CreateTexture(nil, "ARTWORK")

  art:SetTexture(SIGN)
  art:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  art:SetPoint("TOPLEFT", 1.5, -1.5)
  art:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
  pin:SetScript("OnClick", function(self) Siege.Go(self.one) end)
  pin:SetScript("OnEnter", function(self)
    local state = Siege.State()

    -- the map lies above the game's normal tooltip
    WorldMapTooltip:SetOwner(self, "ANCHOR_RIGHT")
    WorldMapTooltip:SetText(self.one[1], 1, 0.82, 0.4)
    WorldMapTooltip:AddLine(BN.Tongue("Signs you up for Wintergrasp"), 0.85, 0.8, 0.88)

    if state.wait then
      WorldMapTooltip:AddLine(BN.Speak("Next battle in %s", BN.Clock(state.wait)), 1, 1, 1)
    end

    WorldMapTooltip:AddLine(BN.Tongue(Siege.Words()), 0.56, 0.88, 0.63, 1)
    WorldMapTooltip:AddLine(BN.Tongue("Click: Moophisto leads you there"), 1, 1, 1)
    WorldMapTooltip:Show()
  end)
  pin:SetScript("OnLeave", function() WorldMapTooltip:Hide() end)

  return pin
end

function Siege.Pins()
  local on = WorldMapButton and BN.opt and BN.opt.siegemap and WorldMapButton:IsVisible()
  local zone = on and BN.ZoneOnMap()
  local used = 0

  -- below Dalaran is another map
  if zone and zone.key == "Dalaran" and (tonumber(GetCurrentMapDungeonLevel()) or 0) > 1 then
    zone = nil
  end

  for _, one in ipairs(zone and Siege.People() or {}) do
    if one[7] == zone.key then
      local px, py = BN.Percent(zone, one[3], one[4])

      used = used + 1
      pins[used] = pins[used] or Pin()
      pins[used].one = one
      pins[used]:ClearAllPoints()
      pins[used]:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", px / 100 * WorldMapDetailFrame:GetWidth(), -py / 100 * WorldMapDetailFrame:GetHeight())
      pins[used]:Show()
    end
  end

  for index = used + 1, #pins do
    pins[index]:Hide()
  end
end

BN.Start(function()
  local shown

  BN.Every(5, function()
    BN.Safe(Ask)

    -- the bar and the page have another number now
    local now = Siege.Short()

    if now ~= shown then
      shown = now

      if BN.opt.pursesiege then
        BN.Changed()
      end
    end
  end)
  BN.Every(0.5, function()
    if WorldMapButton and WorldMapButton:IsVisible() or pins[1] and pins[1]:IsShown() then
      Siege.Pins()
    end
  end)
end)

for _, event in ipairs({ "BATTLEFIELD_MGR_QUEUE_REQUEST_RESPONSE", "BATTLEFIELD_MGR_ENTERED", "BATTLEFIELD_MGR_EJECTED", "BATTLEFIELD_MGR_ENTRY_INVITE" }) do
  BN.On(event, function()
    BN.StopSoon("siege")
    BN.Changed()
  end)
end
