-- /moo debug: what addons say to each other. They do that in chat channels that stay out of your chat window, and in messages that the game never shows.
-- This window shows all of them that you're in, live. It only listens while it's open.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local date, find, format, gsub, lower, match, sub = date, string.find, string.format, string.gsub, string.lower, string.match, string.sub

local WIDE, HIGH, FOLDED, BAR = 640, 380, 300, 34
local KEEP = 400                        -- lines
local MINUTE = 60

-- whose channels these are
local KNOWN = { bullherd = "Bull Necessities by Moophisto, older versions: builds and setups", mooherd = "Moophisto's addons: builds, offers, and how many players there are",
  mooherd2 = "The same with a password, from 1.6.4 on", mooservices = "Moophisto's Tradesman Panel, older versions: services and Donation Points",
  frostveil2 = "Frostveil Finder: Gifts and Presents", frostveil = "Frostveil Finder, an old version", [lower(BN.OTHER)] = "What other players have: builds, tomes, portals", betterebon = "BetterEbon", wrbuildssync = "Better Nexus: builds",
  ebontomehunternet = "EbonTomeHunter" }

local window
local lines = {}                        -- { at, from, who, text }
local counts = {}                       -- where from -> { times }
local only                              -- "all", the name of a channel in small letters, or "addon" for the messages
local paused = false
local fresh = true

local function Mine(name)
  return KNOWN[lower(name)]
end

-- The channels that you're in: { { number, name, hidden }, ... }. Hidden are those that no window of the normal chat shows. The ones of addons are hidden even when a window has them,
-- because the addons themselves keep their lines out of it.
function BN.Channels()
  local list, shown, all = {}, {}, { GetChannelList() }

  for index = 1, NUM_CHAT_WINDOWS or 10 do
    local names = { GetChatWindowChannels(index) }

    for place = 1, #names, 2 do
      shown[lower(tostring(names[place]))] = true
    end
  end

  for index = 1, #all - 1 do
    if type(all[index]) == "number" and type(all[index + 1]) == "string" then
      local name = all[index + 1]

      list[#list + 1] = { all[index], name, hidden = KNOWN[lower(name)] ~= nil or not shown[lower(name)] and not shown[lower(match(name, "^(.-) %- ") or name)] }
    end
  end

  return list
end

local function Note(from, who, text)
  if not window or not window:IsShown() then
    return
  end

  counts[from] = counts[from] or {}
  counts[from][#counts[from] + 1] = GetTime()

  if paused then
    return
  end

  lines[#lines + 1] = { time(), from, who or "", text or "" }

  if #lines > KEEP then
    table.remove(lines, 1)
  end

  if only == "all" or only == from then
    window.Write(lines[#lines])
  end
end

-- lines in the last minute
local function Rate(from)
  local list, now = counts[from] or {}, GetTime()

  while list[1] and now - list[1] > MINUTE do
    table.remove(list, 1)
  end

  return #list
end

-- characters that would do something in the chat are shown as they are
local function Plain(text)
  return (gsub(gsub(text, "|", "||"), "[%c]", "."))
end

local function Options()
  local list = { { "all", "Everything" } }

  for _, one in ipairs(BN.Channels()) do
    if one.hidden then
      list[#list + 1] = { lower(one[2]), one[2], Mine(one[2]) or "Some addon, or a channel of your own that no chat window shows." }
    end
  end

  list[#list + 1] = { "addon", "Addon messages", "What addons send straight to a player or to your group and guild. The game never shows it." }

  return list
end

local function Fill()
  window.talk:Clear()

  for _, line in ipairs(lines) do
    if only == "all" or only == line[2] then
      window.Write(line)
    end
  end
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesDebug", UIParent)
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  MooSkin.Fill(UI.Soft(window, nil, 10), "ground")
  UI.Edge(window, 0.75)
  UI.Place(window, "debug", 0, -40)
  UI.Drag(window, "debug")
  tinsert(UISpecialFrames, "BullNecessitiesDebug")

  local body = UI.Body(window)

  UI.Moo(window, 12, 6, -4, 26)
  UI.Line(window, "GameFontNormal", 38, -11, 200):SetText("Hidden channels")

  local close = UI.Button(window, "", 0, 0, 20, function() window:Hide() end, "quiet", 20)

  UI.Corner(close, -7, -7)
  UI.Tip(close, "Close", "It stops listening then.")
  MooSkin.Fill(UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"), "soft")
  UI.Fold(window, FOLDED, BAR, -31, -7, 20)
  window.drop = UI.Drop(body, 12, -42, 190, Options, function() return only end, function(value)
    only = value
    Fill()
    BN.Changed()
  end)
  window.stop = UI.Button(body, "", 210, -42, 70, function() paused = not paused end, "quiet", 20)
  UI.Button(body, "Clear", 284, -42, 60, function()
    lines, counts = {}, {}
    Fill()
  end, "quiet", 20)
  UI.Button(body, "Copy", 348, -42, 60, function()
    local list = {}

    for _, line in ipairs(lines) do
      if only == "all" or only == line[2] then
        list[#list + 1] = format("%s %s %s: %s", date("%H:%M:%S", line[1]), line[2], line[3], line[4])
      end
    end

    UI.CodeBox("Copy these lines", "Ctrl+C copies them, for a bug report for example.", table.concat(list, "\n"))
  end, "quiet", 20)
  window.rate = UI.Line(body, "GameFontHighlightSmall", 414, -47, 214, "RIGHT")
  window.about = UI.Line(body, "GameFontHighlightSmall", 16, -70, WIDE - 32)
  MooSkin.Ink(window.about, "soft")
  MooSkin.Ink(window.rate, "soft")

  local back = UI.Box(body, 12, -90, WIDE - 24, HIGH - 102)
  local talk = CreateFrame("ScrollingMessageFrame", nil, back)

  window.talk = talk
  talk:SetPoint("TOPLEFT", 7, -6)
  talk:SetWidth(WIDE - 38)
  talk:SetHeight(HIGH - 114)
  talk:SetFontObject(MooSize.Font("GameFontHighlightSmall"))
  talk:SetJustifyH("LEFT")
  talk:SetFading(false)
  talk:SetMaxLines(KEEP)
  talk:EnableMouseWheel(true)
  talk:SetScript("OnMouseWheel", function(self, turn)
    for _ = 1, 4 do
      if turn > 0 then
        self:ScrollUp()
      else
        self:ScrollDown()
      end
    end
  end)

  function window.Write(line)
    talk:AddMessage(format("|cff8a7f90%s|r |cffffb347%s|r |cffd9c7f0%s|r %s", date("%H:%M:%S", line[1]), line[2], line[3], Plain(line[4])), 0.9, 0.87, 0.84)
  end

  window:SetScript("OnShow", BN.Changed)
  window:SetScript("OnHide", BN.Changed)
end

-- /moo debug opens it and closes it. show: only opens
function BN.ToggleDebug(show)
  if not window then
    only = "all"
    Build()
  end

  if window:IsShown() and not window.folded and not show then
    window:Hide()
    return
  end

  window:Show()
  window:Fold(false)

  if fresh then
    fresh = false

    -- what's there right now, as the first lines
    for _, one in ipairs(BN.Channels()) do
      Note(one.hidden and lower(one[2]) or "chat", "", format("%d. %s%s%s", one[1], one[2], one.hidden and ", hidden" or ", in your chat window", Mine(one[2]) and ": " .. Mine(one[2]) or ""))
    end

    counts = {}
  end

  BN.Changed()
end

-- what strangers have written that broke something
BN.Noted(function()
  local last = MooHerd.junk and MooHerd.junk[#MooHerd.junk]

  return last and format("%d broken lines in hidden channels, the last one %s: %s", MooHerd.junked, last.word, match(last.problem, "([^\\]+)$") or last.problem) or nil
end)

BN.On("CHAT_MSG_CHANNEL", function(text, who, _, _, _, _, _, _, channel)
  if window and window:IsShown() and type(channel) == "string" and type(text) == "string" then
    local name = lower(channel)

    for _, one in ipairs(BN.Channels()) do
      if lower(one[2]) == name and one.hidden then
        Note(name, who, text)
        return
      end
    end
  end
end)
BN.On("CHAT_MSG_ADDON", function(prefix, text, how, who)
  Note("addon", format("%s, %s", tostring(who or ""), lower(tostring(how or ""))), tostring(prefix) .. " " .. tostring(text))
end)

BN.View(function()
  if window and window:IsShown() then
    window.drop:Refresh()
    window.stop:Words(paused and "Go on" or "Pause")
  end
end)

BN.Start(function()
  BN.Every(1, function()
    if window and window:IsShown() and not window.folded then
      local sum = 0

      for from in pairs(counts) do
        sum = sum + (only == "all" and Rate(from) or only == from and Rate(from) or 0)
      end

      -- which ones are there, and how much goes on in each
      local names = {}

      for _, one in ipairs(BN.Channels()) do
        names[#names + 1] = one.hidden and format("%s %d", one[2], Rate(lower(one[2]))) or nil
      end

      names[#names + 1] = format("addon messages %d", Rate("addon"))
      window.rate:SetText(format("%s in the last minute%s", BN.Plural(sum, "line"), paused and ", paused" or ""))
      window.about:SetText(only == "all" and "In the last minute: " .. table.concat(names, ", ") or only == "addon" and
        "What addons send straight to a player, or to your group and guild." or Mine(only) or "Some addon, or a channel of your own.")
    end
  end)
end)
