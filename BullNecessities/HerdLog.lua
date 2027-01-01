-- What's written in The Herd, kept for Moophisto: a bug report in there is gone with the next logout otherwise (his own wish, 2027-01-01). Only his addon keeps it, only what's written in that one channel, and it
-- stays on his computer, in BullNecessitiesHerdLog, which has nothing else in it. Nothing is sent anywhere. Everybody can read in the tab that he does that, see PageChat.lua.
-- The game tells an addon only what's said while one is logged in, and writes it to the disk with a logout or a /reload.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local concat, date, find, format, gmatch, insert, lower, match, max, min = table.concat, date, string.find, string.format, string.gmatch, table.insert, string.lower, string.match, math.max, math.min

local VERSION = 1
local KEEP, SPARE = 20000, 500          -- so many lines stay. The oldest go in one piece, because each time it's a lot of work.
local PAGE = 300                        -- lines that the window shows at once
local LETTERS = 50000                   -- that one can copy at once
local WIDE, HIGH, FOLDED, BAR = 640, 400, 300, 34

local Log = {}

BN.HerdLog = Log

local window
local words, back = "", 0               -- what's searched, and how many of the newest hits are skipped

-- is this his account?
function Log.On()
  return BN.Bell.Boss()
end

local function Store()
  local store = BullNecessitiesHerdLog

  if type(store) ~= "table" or type(store.lines) ~= "table" then
    store = { version = VERSION, lines = {} }
    BullNecessitiesHerdLog = store
  end

  return store.lines
end

function Log.Keep(name, text)
  local lines = Store()

  lines[#lines + 1] = format("%d|%s|%s", time(), name, BN.Bare(text))

  if #lines > KEEP + SPARE then
    local kept = {}

    for index = #lines - KEEP + 1, #lines do
      kept[#kept + 1] = lines[index]
    end

    BullNecessitiesHerdLog.lines = kept
  end
end

local function Read(line)
  local at, name, text = match(line, "^(%d+)|([^|]*)|(.*)$")

  return tonumber(at), name, text
end

local function Plain(line)
  local at, name, text = Read(line)

  return at and format("%s %s: %s", date("%Y-%m-%d %H:%M", at), name, text) or nil
end

-- The lines that have all of these words, in the name, in the text or in the date, the oldest first
function Log.Find(text)
  local list, wanted = {}, {}

  for word in gmatch(lower(text or ""), "%S+") do
    wanted[#wanted + 1] = word
  end

  for _, line in ipairs(Store()) do
    local plain = Plain(line)
    local low, fits = plain and wanted[1] and lower(plain), plain ~= nil

    for _, word in ipairs(wanted) do
      fits = fits and find(low, word, 1, true) ~= nil
    end

    list[#list + 1] = fits and plain or nil
  end

  return list
end

local function Fill()
  local list = Log.Find(words)

  back = max(0, min(back, #list - 1))

  local last = #list - back
  local first = max(1, last - PAGE + 1)

  window.list, window.last = list, last
  window.talk:Clear()

  for index = first, last do
    local day, rest = match(list[index], "^(%S+ %S+) (.*)$")

    window.talk:AddMessage(format("|cff8a7f90%s|r %s", day, rest), 0.9, 0.87, 0.84)
  end

  window.about:SetText(#list == 0 and (words == "" and "Nothing yet. What's written in The Herd while you're logged in comes in here." or "No line has all of these words.") or format("Lines %d to %d of %d", first, last, #list))
  window.older:Usable(first > 1)
  window.newer:Usable(back > 0)
end

-- the lines up to the last one that's shown, as many as fit
local function Copy()
  local parts, letters, index = {}, 0, window.last

  while index > 0 and letters + #window.list[index] < LETTERS do
    insert(parts, 1, window.list[index])
    letters, index = letters + #window.list[index] + 1, index - 1
  end

  UI.CodeBox("Copy these lines", index > 0 and format("Ctrl+C copies the last %d of them. For the ones before, go to Older first, or search.", #parts) or "Ctrl+C copies all of them.", concat(parts, "\n"))
end

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesHerdLogWindow", UIParent)
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  UI.Fill(window, 0.06, 0.05, 0.08, 0.97)
  UI.Edge(window, 0.75)
  UI.Place(window, "herdlog", 0, -40)
  UI.Drag(window, "herdlog")
  UI.Escape("BullNecessitiesHerdLogWindow")

  local body = UI.Body(window)

  UI.Moo(window, 12, 6, -4, 26)
  UI.Line(window, "GameFontNormal", 38, -11, 240):SetText("What was said in The Herd")

  local close = UI.Button(window, "", 0, 0, 20, function() window:Hide() end, "quiet", 20)

  UI.Corner(close, -7, -7)
  UI.Tip(close, "Close")
  UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  UI.Fold(window, FOLDED, BAR, -31, -7, 20)
  window.find = UI.Input(body, 8, -38, 250, 80, "Search: a name, a word, or 2027-01-31", function(text)
    words, back = text, 0
    Fill()
  end)
  window.older = UI.Button(body, "Older", 264, -38, 60, function()
    back = back + PAGE
    Fill()
  end, "quiet", 20)
  window.newer = UI.Button(body, "Newer", 328, -38, 60, function()
    back = max(0, back - PAGE)
    Fill()
  end, "quiet", 20)
  UI.Button(body, "Copy", 392, -38, 60, Copy, "quiet", 20)
  UI.Button(body, "Delete all", WIDE - 88, -38, 80, function()
    UI.Ask("Delete what was said in The Herd?", "All lines go away, for good.", "Delete it", function()
      BullNecessitiesHerdLog = nil
      back = 0
      Fill()
    end, "Keep it", true)
  end, "quiet", 20)
  window.about = UI.Line(body, "GameFontHighlightSmall", 10, -64, WIDE - 20)
  window.about:SetTextColor(0.72, 0.67, 0.74)

  local box = UI.Box(body, 8, -80, WIDE - 16, HIGH - 88)
  local talk = CreateFrame("ScrollingMessageFrame", nil, box)

  window.talk = talk
  talk:SetPoint("TOPLEFT", 7, -6)
  talk:SetWidth(WIDE - 30)
  talk:SetHeight(HIGH - 100)
  talk:SetFontObject(MooSize.Font("GameFontHighlightSmall"))
  talk:SetJustifyH("LEFT")
  talk:SetFading(false)
  talk:SetMaxLines(PAGE)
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
end

-- /bull herdlog, or the button in the tab. text: what to search for
function Log.Toggle(text)
  if not Log.On() then
    return
  elseif not window then
    Build()
  end

  if text and text ~= "" then
    words = text
  elseif window:IsShown() and not window.folded then
    window:Hide()
    return
  end

  back = 0
  window:Show()
  window:Fold(false)
  window.find:Write(words)
  Fill()
end

BN.On("CHAT_MSG_CHANNEL", function(text, name, _, _, _, _, _, _, channel)
  if type(channel) ~= "string" or lower(channel) ~= BN.HerdChat.ROOM or type(text) ~= "string" or text == "" or type(name) ~= "string" or name == "" or not Log.On() then
    return
  end

  Log.Keep(name, text)

  -- whoever reads the older ones isn't pulled away from them
  if window and window:IsShown() and not window.folded and back == 0 then
    Fill()
  end
end)
