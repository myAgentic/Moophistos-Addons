-- Side by side with ElvUI, and what this addon adds to it. ElvUI belongs to its own makers, and nothing of it is in here: this finds it, switches it on or off, gives it texts for its bars, and puts the
-- Torment and the prestige of players onto its frames. The texts are made for LibDataBroker, which ElvUI brings along, so other bars that know that one can show them, too.

local _, BN = ...
local CreateFrame = MooSize.Frame

local format, match = string.format, string.match
local floor = math.floor

local FOLDER = "ElvUI"
local MORE = { "ElvUI_OptionsUI", "ElvUI_Config" }   -- its settings are an addon of their own
local EVERY = 0.5

local Elv = {}

BN.Elvui = Elv

-- one of its parts, "Chat" or "Bags" for example, or nil
function BN.Elv(part)
  local core = type(_G.ElvUI) == "table" and _G.ElvUI[1]

  if type(core) ~= "table" or type(core.GetModule) ~= "function" then
    return nil
  end

  local ok, one = pcall(core.GetModule, core, part, true)

  return ok and type(one) == "table" and one or nil
end

-- "on", "off" when it's there and the game doesn't load it, or "none". And its version.
function Elv.State()
  local name, _, _, _, _, reason = GetAddOnInfo(FOLDER)

  if IsAddOnLoaded(FOLDER) then
    return "on", GetAddOnMetadata(FOLDER, "Version")
  elseif name and reason ~= "MISSING" then
    return "off", GetAddOnMetadata(FOLDER, "Version")
  end

  return "none"
end

function Elv.Switch(on)
  local run = on and EnableAddOn or DisableAddOn

  for _, name in ipairs({ FOLDER, MORE[1], MORE[2] }) do
    if select(6, GetAddOnInfo(name)) ~= "MISSING" then
      run(name)
    end
  end

  ReloadUI()
end

-- ElvUI's own settings
function Elv.Settings()
  local core = type(_G.ElvUI) == "table" and _G.ElvUI[1]

  for _, name in ipairs({ "ToggleOptionsUI", "ToggleConfig", "ToggleOptions" }) do
    if type(core) == "table" and type(core[name]) == "function" then
      BN.Safe(core[name], core)
      return true
    end
  end

  return false
end

-- The texts for the bars: { name, title, text() = what stands there, or nil when that isn't known yet, click(button), tip(tooltip) }

local function Money(currency, word)
  return function()
    local amount = BN.Purse.Amount(currency)

    return amount and BN.Speak(word, BN.Short(amount)) or nil
  end
end

local function Page(...)
  local where = { ... }

  return function() BN.OpenPage(where[1], where[2]) end
end

local TEXTS = {
  { "BN Torment", "Your Torment", function()
    local tier = BN.Torment.Now()

    return tier and (tier > 1 and BN.Speak("Torment %s", MooLadder.Roman(tier - 1)) or BN.Tongue("Normal")) or nil
  end, function(frame) BN.Torment.OpenList(frame) end, function() return BN.Torment.Words() end },
  { "BN Ashes", "Soul Ashes", Money("ash", "%s ashes"), Page("ash", "soul") },
  { "BN Shards", "Soul Shards", Money("shard", "%s shards"), Page("ash", "soul") },
  { "BN Orbs", "Orbs of Lost Memories", function() return BN.Plural(BN.Echoes.Orbs(), "orb") end, Page("echoes", "mine") },
  { "BN Essence", "Soul Essence", Money("essence", "%s essence"), Page("ash", "essence") },
  { "BN Lockout", "Dungeon Lockout Countdown", function()
    local count, most, wait = BN.Hour.Clock()

    if not count then
      return BN.Tongue("from level 80 on")
    end

    return wait and wait > 0 and BN.Speak("next dungeon in %s", BN.Clock(wait)) or BN.Speak("%d left", math.max(0, most - count))
  end, function() BN.Countdown.Switch(not BN.Countdown.Shown()) end },
  { "BN Build", "Your build", function()
    local build = BN.Build()
    local progress = build and BN.Echoes.Progress(build)

    return progress and BN.Speak("build %d of %d", progress.have, progress.want) or BN.Tongue("no build")
  end, Page("tomes") },
  { "BN DPS", "Moo's Meter", function()
    local fight = BN.Meter.Now() or BN.Meter.Runs()

    return BN.Speak("%s DPS", BN.Short(floor(BN.Meter.Mine(fight) + 0.5)))
  end, Page("meter") },
}

Elv.TEXTS = TEXTS

local made = {}                         -- the name of a text -> its object

local function Make()
  local stub = _G.LibStub
  local ok, broker = pcall(function() return stub and stub("LibDataBroker-1.1", true) end)

  if not ok or type(broker) ~= "table" or type(broker.NewDataObject) ~= "function" then
    return
  end

  for _, text in ipairs(TEXTS) do
    if not made[text[1]] then
      local fine, one = pcall(broker.NewDataObject, broker, text[1], { type = "data source", label = BN.Tongue(text[2]), text = "...", icon = BN.ART .. "Icon",
        OnClick = function(frame, button) BN.Safe(text[4], frame, button) end, OnTooltipShow = function(tooltip)
          tooltip:AddLine(BN.Tongue(text[2]), 1, 0.82, 0.4)

          if text[5] then
            tooltip:AddLine(text[5]() or "", 0.93, 0.9, 0.86, true)
          end

          tooltip:AddLine(BN.Tongue("Click: opens it in Bull Necessities by Moophisto."), 0.62, 0.57, 0.66, true)
        end })

      made[text[1]] = fine and one or nil
    end
  end
end

-- what a text says right now
function Elv.Says(text)
  local ok, words = pcall(text[3])

  return ok and type(words) == "string" and words or "..."
end

-- Where a text stands on ElvUI's bars. place: "RightChatDataPanel.left", or "LeftMiniPanel" for those that only have one.

Elv.PLACES = { { "", "Not shown" }, { "LeftChatDataPanel.left", "Left chat, left" }, { "LeftChatDataPanel.middle", "Left chat, middle" }, { "LeftChatDataPanel.right", "Left chat, right" },
  { "RightChatDataPanel.left", "Right chat, left" }, { "RightChatDataPanel.middle", "Right chat, middle" }, { "RightChatDataPanel.right", "Right chat, right" },
  { "LeftMiniPanel", "Minimap, left" }, { "RightMiniPanel", "Minimap, right" } }

local function Panels()
  local core = type(_G.ElvUI) == "table" and _G.ElvUI[1]
  local texts = type(core) == "table" and type(core.db) == "table" and core.db.datatexts

  return type(texts) == "table" and type(texts.panels) == "table" and texts.panels or nil
end

local function At(place, name)
  local panels = Panels()
  local panel, side = match(place, "^(%a+)%.?(%a*)$")

  if not panels or not panel then
    return nil
  elseif side == "" then
    if name then
      panels[panel] = name
    end

    return panels[panel]
  elseif type(panels[panel]) == "table" then
    if name then
      panels[panel][side] = name
    end

    return panels[panel][side]
  end
end

function Elv.Place(name)
  for index = 2, #Elv.PLACES do
    if At(Elv.PLACES[index][1]) == name then
      return Elv.PLACES[index][1]
    end
  end

  return ""
end

-- puts a text there, and what stood there before comes back when it leaves again
function Elv.Put(name, place)
  local before = BN.Under(BN.db, "elvbars")
  local old = Elv.Place(name)

  if not Panels() or old == place then
    return
  elseif old ~= "" then
    At(old, before[old] or "")
    before[old] = nil
  end

  if place ~= "" then
    local there = At(place)

    before[place] = before[place] or type(there) == "string" and not made[there] and there or ""
    At(place, name)
  end

  local texts = BN.Elv("DataTexts")

  if texts and type(texts.LoadDataTexts) == "function" then
    BN.Safe(texts.LoadDataTexts, texts)
  end

  BN.Changed()
end

-- What this addon knows of a player: his Torment and his prestige, out of what he has said in a chat or shared himself. Both can be nil.
function Elv.Standing(name, class)
  local setup = BN.Setups.Of(name, class)
  local torment, prestige = BN.Chat.Torment(name), BN.Chat.Rank(name)

  if name == BN.name then
    torment = BN.Torment.Now()
    torment = torment and torment - 1 or nil
  end

  return torment or setup and setup.torment or nil, prestige ~= "" and prestige or setup and (setup.prestige or 0) > 0 and "P" .. setup.prestige .. " " or nil
end

local signs = {}                        -- a frame of ElvUI -> the words above it

local function Frames(run)
  for _, name in ipairs({ "Target", "Focus" }) do
    run(_G["ElvUF_" .. name])
  end

  for _, group in ipairs({ "Party", "Raid", "Raid40" }) do
    for party = 1, 8 do
      if not _G[format("ElvUF_%sGroup%d", group, party)] then
        break
      end

      for index = 1, 5 do
        run(_G[format("ElvUF_%sGroup%dUnitButton%d", group, party, index)])
      end
    end
  end
end

local function Sign(frame)
  if type(frame) ~= "table" or not frame.GetAttribute then
    return
  end

  local unit = frame:IsVisible() and (frame.unit or frame:GetAttribute("unit")) or nil
  local words = ""

  if BN.opt.elvframes and type(unit) == "string" and UnitIsPlayer(unit) then
    local torment, prestige = Elv.Standing(UnitName(unit), select(2, UnitClass(unit)))

    words = (prestige or "") .. (torment and torment > 0 and "T " .. MooLadder.Roman(torment) or "")
  end

  if words == "" and not signs[frame] then
    return
  elseif not signs[frame] then
    local above = CreateFrame("Frame", nil, frame)

    above:SetFrameLevel(frame:GetFrameLevel() + 130)
    above:SetWidth(10)
    above:SetHeight(10)
    above:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    signs[frame] = MooSize.Text(above, "GameFontNormalSmall")
    signs[frame]:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -3, 4)
    signs[frame]:SetJustifyH("RIGHT")
  end

  if signs[frame].says ~= words then
    signs[frame].says = words
    signs[frame]:SetText(words)
  end
end

function Elv.Signs()
  return signs
end

BN.Start(function()
  Make()
  BN.Every(EVERY, function()
    if not BN.Switch.On("elv") then
      return
    end

    for _, text in ipairs(TEXTS) do
      local one = made[text[1]]
      local words = one and Elv.Says(text)

      if one and one.text ~= words then
        one.text = words
      end
    end

    if Elv.State() == "on" then
      Frames(Sign)
    end
  end)
end)
