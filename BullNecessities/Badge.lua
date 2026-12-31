-- Moophisto's badge: a golden seal in front of his name says that it's really him who writes, whichever of his characters he's on (his own wish). It can't be copied. What proves it is his seal under "this character is
-- Moophisto, until that day", and only his key makes one that fits, see Seal.lua. The key never leaves his computer. The name of the character and the realm are part of what's sealed, and the server says who has sent a
-- line, so nobody can use it for a character of his own. After four weeks it's worth nothing any more, should somebody else ever get that name.
--
-- There's no list of his characters either: the one that he writes to hears about the character that he's on, and when he writes into a chat for many, the hidden channel does.
--
--   As a whisper behind the prefix BNMooSeal:   <letters>
--   In the hidden channel:                      moos;<letters>;?

local _, BN = ...

local Seal = BN.Seal
local concat, find, floor, format, lower, match, sub = table.concat, string.find, math.floor, string.format, string.lower, string.match, string.sub

local PREFIX, WORD = "BNMooSeal", "moos"
local BETWEEN, KIND, SEAL = "\1", "M", 128
local DAY, GOOD, FRESH = 86400, 28, 10  -- how many days a seal is good for, and with fewer than so many left he makes a new one
local SLACK = 2                         -- the clocks of two computers are never the same
local AGAIN, LOUD = 1200, 600           -- seconds until the same player hears it again, and until the channel does
local WAIT = 25                         -- seconds after the login until a new one is made, that keeps the game busy for a moment
local WRONG, MOST = 3, 60               -- whoever has sent so many false ones isn't listened to any more, and so many real ones are kept
local EVENTS = { "SAY", "YELL", "GUILD", "OFFICER", "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "BATTLEGROUND", "BATTLEGROUND_LEADER", "CHANNEL", "EMOTE" }

local Badge = { ART = BN.ART .. "Seal" }

BN.Badge = Badge

local real = {}                         -- small name -> the last day that his seal is good for
local wrong = {}                        -- small name -> how many false ones
local told = {}                         -- small name -> when he has heard it
local loud = -9999                      -- when the channel has heard it
local making, tried                     -- a new one is on its way, and there was no use in it

local function Today()
  return floor(time() / DAY)
end

-- a few letters that stand for the realm, whatever language its name is in
local function Realm()
  return sub(Seal.Pack(Seal.Hash("realm " .. lower(GetRealmName() or ""))), 1, 5)
end

local function Store()
  return BN.Under(BN.db, "moos")
end

-- For whom a seal is, and until which day: name, day. nil when it isn't one, isn't his, or isn't worth anything any more.
local function Read(raw)
  local bytes = type(raw) == "string" and #raw < 240 and Seal.Unpack(raw) or ""
  local body = #bytes > SEAL and sub(bytes, 1, -SEAL - 1) or ""
  local realm, name, day = match(body, "^" .. KIND .. BETWEEN .. "(.-)" .. BETWEEN .. "(.-)" .. BETWEEN .. "(%d+)$")

  day = tonumber(day)

  if not day or realm ~= Realm() or day < Today() or day > Today() + GOOD + SLACK or not Seal.Check(body, sub(bytes, -SEAL)) then
    return nil
  end

  return name, day
end

-- Is this one of Moophisto's characters? Only what he has proven counts.
function Badge.Is(name)
  if not BN.ready or type(name) ~= "string" or name == "" then
    return false
  end

  local key = lower(name)

  -- from an earlier login: looked at once more
  if real[key] == nil then
    local raw = Store()[key]
    local whose, day = nil, nil

    if raw then
      whose, day = Read(raw)
    end

    real[key] = whose and lower(whose) == key and day or 0
    Store()[key] = real[key] > 0 and raw or nil
  end

  return real[key] >= Today()
end

-- Somebody says that he's Moophisto. It only counts for the character that says it.
local function Take(raw, sender)
  local key = lower(sender or "")

  if key == "" or (wrong[key] or 0) >= WRONG or Store()[key] == raw and Badge.Is(sender) then
    return
  end

  local name, day = Read(raw)

  if not name or lower(name) ~= key then
    wrong[key] = (wrong[key] or 0) + 1
    return
  end

  local count = 0

  for _ in pairs(Store()) do
    count = count + 1
  end

  if count >= MOST then
    BN.db.moos = {}
  end

  real[key], Store()[key] = day, raw

  if BN.ChatRefill then
    BN.ChatRefill()                     -- the lines that are there already get it, too
  end

  BN.Changed()
end

-- His own side

local function Key()
  return lower(BN.name or "") .. "-" .. Realm()
end

-- he has the key, and he wants it
function Badge.On()
  return BN.ready and BN.Bell.CanRing() and BN.db.badge ~= false
end

-- the seal of this character, or nil. Without a good one a new one gets made meanwhile.
local function Mine()
  if not Badge.On() then
    return nil
  end

  local store = BN.Under(BN.db, "badges")
  local raw = store[Key()]
  local name, day = nil, nil

  if raw then
    name, day = Read(raw)
  end

  if not (name and day - Today() >= FRESH) and not making and not tried and not UnitAffectingCombat("player") then
    local body = concat({ KIND, Realm(), BN.name, Today() + GOOD }, BETWEEN)

    making = true
    Seal.Make(Seal.Key(BN.db.bellkey), body, function(seal)
      making, tried = nil, seal == nil

      if seal then
        store[Key()] = Seal.Pack(body .. seal)
        Take(store[Key()], BN.name)

        if not raw then
          BN.Say("Your seal for this character is ready. Whoever you write to sees that you're Moophisto, and nobody can copy it. /bull badge switches that off.")
        end
      end
    end)
  end

  return name and raw or nil
end

-- the one that he writes to
local function Tell(name)
  local raw, key = Mine(), lower(name or "")

  if raw and key ~= "" and key ~= lower(BN.name) and GetTime() - (told[key] or -9999) > AGAIN then
    told[key] = GetTime()
    SendAddonMessage(PREFIX, raw, "WHISPER", name)
  end
end

-- everybody, because he has just written something that many can read
local function Shout()
  local raw = Mine()

  if raw and _G.MooHerd and MooHerd.Tell and GetTime() - loud > LOUD then
    loud = GetTime()
    MooHerd:Tell(format("%s;%s;?", WORD, raw))
  end
end

function Badge.Switch(on)
  if not BN.Bell.CanRing() then
    BN.Say("Only Moophisto has a seal like that, and it takes his key.")
    return
  end

  if on == nil then
    on = BN.db.badge == false
  end

  BN.db.badge = on and true or false
  told, loud, tried = {}, -9999, nil
  BN.Say(on and "Whoever you write to sees that you're Moophisto, on every character." or "Nobody hears any more that you're Moophisto. Who has seen it already still knows it for some weeks.")
  Mine()

  if BN.ChatRefill then
    BN.ChatRefill()
  end

  BN.Changed()
end

-- What others see

-- in front of a name. link: with a tooltip, that only works in Moo Chat.
function Badge.Mark(link)
  local art = "|T" .. Badge.ART .. ":14:14:0:0|t"

  return link and "|Hbnseal:1|h" .. art .. "|h " or art .. " "
end

function Badge.Tip(tooltip)
  tooltip:AddLine("|T" .. Badge.ART .. ":16:16:0:0|t " .. BN.Tongue("This is Moophisto"), 1, 0.83, 0.45)
  tooltip:AddLine(BN.Tongue("He makes Bull Necessities by Moophisto. His own key has proven that it's him, so nobody else can have this seal."), 0.85, 0.8, 0.86, true)
end

-- a small frame with it, for a window: badge:Put(name)
function Badge.Frame(parent, size)
  local badge = CreateFrame("Frame", nil, parent)

  badge:SetWidth(size)
  badge:SetHeight(size)
  badge:EnableMouse(true)
  badge.art = BN.UI.Art(badge, "Seal", 0, 0, size, size, "ARTWORK")
  badge:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    Badge.Tip(GameTooltip)
    GameTooltip:Show()
  end)
  badge:SetScript("OnLeave", function() GameTooltip:Hide() end)
  badge:Hide()

  function badge:Put(name)
    BN.UI.Show(self, name and Badge.Is(name))
  end

  return badge
end

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix == PREFIX and way == "WHISPER" and BN.ready and type(sender) == "string" and sender ~= BN.name then
    Take(text, sender)
  end
end)

BN.On("CHAT_MSG_WHISPER_INFORM", function(_, to) Tell(to) end)

for _, event in ipairs(EVENTS) do
  BN.On("CHAT_MSG_" .. event, function(text, who)
    -- the hidden channels are chats, too
    if who == BN.name and Badge.On() and not (event == "CHANNEL" and find(text or "", "^MOO%d ")) then
      Shout()
    end
  end)
end

BN.Start(function()
  if _G.MooHerd and MooHerd.Listen then
    MooHerd:Listen(WORD, function(rest, sender) Take(match(rest or "", "^([^;]+);"), sender) end)
  end

  BN.After(WAIT, function()
    if Mine() then
      Badge.Is(BN.name)
    end
  end)
end)
