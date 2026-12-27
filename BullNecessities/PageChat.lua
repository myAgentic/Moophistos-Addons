-- Moo Chat on the screen: at the left who you talk to, at the right what was said, and below it the line to write in. The page in the big window and the small
-- window of its own show the same. What was said is in Chat.lua.

local _, BN = ...

local UI, Chat = BN.UI, BN.Chat
local floor, max = math.floor, math.max
local date, find, format, gsub, lower, match, sub, upper = date, string.find, string.format, string.gsub, string.lower, string.match, string.sub, string.upper

local SIDE, ROW = 142, 30               -- how wide the list is, and how high one of its lines
local OLDER = 60                        -- so many lines of the past are shown at first
local WEB, NAME, OLD = "bnweb:", "bnname:", "bnold:"    -- our own links: an address, a player, and the lines before the first one

local current                           -- the talk that's open, in both places
local views = {}
local window, waits                     -- the small window, and who has written during a fight
local later = {}                        -- key -> how many lines of the past are shown
local drafts = {}                       -- key -> what you've begun to write there
local closedAt = -9999                  -- when you've closed the small window
local QUIET = 600                       -- seconds after that in which the next whisper only brings its bar
-- two of the game's colors for classes can't be read on this ground
local BRIGHT = { SHAMAN = "|cff4da3ff", DEATHKNIGHT = "|cffff5a6e" }

local function Hex(class)
  local color = RAID_CLASS_COLORS[class or ""]

  return BRIGHT[class or ""] or color and format("|cff%02x%02x%02x", floor(color.r * 255 + 0.5), floor(color.g * 255 + 0.5), floor(color.b * 255 + 0.5)) or "|cffffd9a0"
end

-- "3:05 pm", or "15:05" for those who have the game's clock like that
local function Clock(at)
  if GetCVar and GetCVar("timeMgrUseMilitaryTime") == "1" then
    return date("%H:%M", at)
  end

  return (gsub(lower(date("%I:%M %p", at)), "^0", ""))
end

-- a click on an address copies it
local function Web(text)
  return (gsub(text, "%S+", function(word)
    if not find(word, "|", 1, true) and (find(word, "^https?://%S") or find(word, "^www%.%S") or find(word, "^discord%.gg/%S")) then
      return "|cff8fc7ff|H" .. WEB .. word .. "|h" .. word .. "|h|r"
    end
  end))
end

-- before: what the clock said at the line before. The same time isn't written twice.
local function Words(key, line, before)
  local time = Clock(line.at) ~= before and "|cff8a7f90" .. Clock(line.at) .. "|r " or ""

  if line.who == "game" then
    return time .. "|cffa79cae" .. BN.Tongue(line.text) .. "|r"
  elseif line.who == "me" then
    return time .. Hex(line.class) .. BN.Tongue("You") .. "|r: |cffc9bfd6" .. Web(line.text) .. "|r"
  end

  local name = Chat.IsGroup(key) and "|H" .. NAME .. line.name .. "|h" .. line.name .. "|h" or line.name

  return time .. Hex(line.class) .. name .. "|r: " .. Web(line.text)
end

local function Day(at)
  return date("%Y%j", at) == date("%Y%j") and BN.Tongue("Today") or BN.Day(at, true)
end

-- the beginning of a line, without colors and links
local function Short(text, most)
  text = gsub(gsub(gsub(text, "|H.-|h(.-)|h", "%1"), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")

  if #text <= most then
    return text
  end

  -- not in the middle of a letter that has several bytes
  return (gsub(gsub(sub(text, 1, most), "[\192-\255][\128-\191]*$", ""), "%s+$", "")) .. "..."
end

-- writes the whole talk
local function Fill(view)
  local talk, lines = view.talk, current and Chat.Lines(current) or {}
  local first, last = max(1, #lines - (later[current] or OLDER) + 1), nil

  talk:Clear()

  if first > 1 then
    talk:AddMessage(format("|cff8fc7ff|H%s1|h%s|h|r", OLD, BN.Tongue(BN.Plural(first - 1, "more line") .. " from before, click here")))
  end

  for index = first, #lines do
    local line = lines[index]
    local day = Day(line.at)

    if day ~= last then
      last, view.clock = day, nil
      talk:AddMessage("|cffd9b877" .. day .. "|r")
    end

    talk:AddMessage(Words(current, line, view.clock), 0.98, 0.94, 0.88)
    view.clock = Clock(line.at)
  end

  view.day, view.key, view.filled = last, current, true
  talk:ScrollToBottom()
end

local function OnLink(_, link, text, button)
  if sub(link, 1, #WEB) == WEB then
    UI.CodeBox("Copy the address", "Ctrl+C copies it. I can't open it from here, the game doesn't allow that. Only open what you trust.", sub(link, #WEB + 1))
  elseif sub(link, 1, #NAME) == NAME then
    local name = sub(link, #NAME + 1)

    if name ~= BN.name then
      BN.OpenTalk(name, true)
    end
  elseif sub(link, 1, #OLD) == OLD then
    later[current] = (later[current] or OLDER) + 100

    for _, view in ipairs(views) do
      view.filled = false
    end

    BN.Changed()
  else
    SetItemRef(link, text, button)
  end
end

local function Look(view)
  return view.frame:IsVisible() and true or false
end

-- Another talk. What you've begun to write stays with the one that it was meant for, so that it never goes to somebody else.
local function Switch(key)
  if key == current then
    return
  end

  for _, view in ipairs(views) do
    if current and Look(view) then
      drafts[current] = view.box:GetText()
    end
  end

  current = key

  for _, view in ipairs(views) do
    view.box:Write(key and drafts[key] or "")
  end
end

local function Pick(key)
  Switch(key)
  BN.Changed()
end

local function Refresh(view)
  if not Look(view) then
    return
  end

  local list = Chat.List(view.words)
  local name = view.words ~= "" and Chat.Name(view.words)
  local chosen

  -- a name that you haven't talked to yet
  if name and #name > 1 then
    local there = false

    for _, one in ipairs(list) do
      there = there or one.key == name
    end

    if not there then
      list[#list + 1] = { key = name, title = name, fresh = true, unread = 0, last = "Write to " .. name }
    end
  end

  if current and view.words == "" then
    Chat.Seen(current)
  end

  -- Never a group by itself: whoever tries out the line would write to the whole guild
  for _, one in ipairs(not current and list or {}) do
    if not current and not one.fresh and not one.group then
      Switch(one.key)
    end
  end

  for _, one in ipairs(list) do
    if one.key == current then
      chosen, one.unread = one, 0
    end
  end

  if current then
    Chat.Seen(current)
  end

  view.list.selected = chosen
  view.list:Set(list, view.words ~= "" and "Nobody by that name, and nobody said that." or "Nobody has written to you yet.")

  local group = current and Chat.IsGroup(current)
  local player = current ~= nil and not group

  UI.Show(view.box, current)
  UI.Show(view.send, current)
  UI.Show(view.invite, player)
  UI.Show(view.build, player)
  UI.Show(view.forget, player)
  view.title:SetText(current and (group and Chat.Title(current) or Hex(Chat.Class(current)) .. current .. "|r" .. (Chat.Away(current) and UI.GREY .. (Chat.Away(current) == "AFK" and "  away" or
    "  busy") .. "|r" or "")) or "Moo Chat")
  view.box.hint:SetText(current and "Write to " .. (group and (current == "#guild" and "your guild" or current == "#world" and "the world chat" or "your " .. lower(Chat.Title(current))) or current .. (BN.opt.chatown and ", it only shows up here" or "")) or "")

  if view.key ~= current or not view.filled then
    Fill(view)
  end

  view.none:SetText(not current and "Whispers show up here, one talk per player.\n\nType a name at the top left to write to somebody, or pick one of the groups." or #Chat.Lines(current) == 0 and (group and
    "Nothing said since you logged in." or "Nothing yet. Write the first line.") or "")
  UI.Show(view.down, not view.talk:AtBottom())
end

local function Send(view)
  local text = view.box:GetText()

  if not current or strtrim(text) == "" then
    return
  end

  local ok, why = Chat.Send(current, text)

  if ok then
    view.box:AddHistoryLine(text)
    drafts[current] = nil

    for _, one in ipairs(views) do
      one.box:Write("")
    end

    view.talk:ScrollToBottom()
  elseif why then
    BN.Say(why)
  end
end

-- Builds all of it into a frame. w, h: how much room there is
function BN.ChatView(frame, w, h)
  local view = { frame = frame, words = "" }

  views[#views + 1] = view

  local rows = floor((h - 26) / ROW)

  view.find = UI.Input(frame, 0, 0, SIDE, 40, "Search, or a new name", function(text) view.words = strtrim(text) end, function(text)
    -- Enter takes the first one that was found, and only when there's none it's somebody new
    local found = strtrim(text) ~= "" and Chat.List(strtrim(text))[1]
    local name = found and found.key or Chat.Name(text)

    if name then
      view.find:Write("")
      view.words = ""
      BN.OpenTalk(name, frame ~= (window and window.body))
      view.box:SetFocus()
    end
  end)

  local side = UI.Box(frame, 0, -24, SIDE, h - 24)

  view.list = UI.List(side, 1, -1, SIDE - 2, rows, ROW, function(row)
    row.name = UI.Line(row, "GameFontHighlight", 6, -3, SIDE - 34)
    row.last = UI.Line(row, "GameFontHighlightSmall", 6, -17, SIDE - 16)
    row.last:SetTextColor(0.62, 0.57, 0.65)
    row.spot = UI.Fill(row, 0.85, 0.42, 0.16, 1, "ARTWORK")
    row.spot:ClearAllPoints()
    row.spot:SetPoint("TOPRIGHT", -12, -4)
    row.spot:SetWidth(18)
    row.spot:SetHeight(13)
    row.count = UI.Line(row, "GameFontHighlightSmall", SIDE - 33, -5, 20, "CENTER")
    -- it goes along when a scroll bar makes the row narrower
    row.count:ClearAllPoints()
    row.count:SetPoint("CENTER", row.spot, "CENTER")
  end, function(row, one)
    BN.Verbatim(row.name, one.group and UI.GOLD .. BN.Tongue(one.title) .. "|r" or Hex(one.class) .. one.title .. "|r")
    BN.Verbatim(row.last, Short(one.last or "", 22))
    row.count:SetText(one.unread > 0 and (one.unread > 99 and "99" or one.unread) or "")
    UI.Show(row.spot, one.unread > 0)
    -- what's said in a group isn't said to you
    row.spot:SetTexture(one.group and 0.27 or 0.85, one.group and 0.22 or 0.42, one.group and 0.32 or 0.16, 1)
  end, function(one)
    if one.fresh then
      Chat.Begin(one.key)
    end

    view.find:Write("")
    view.words = ""
    Pick(one.key)
  end)

  local x, wide = SIDE + 8, w - SIDE - 8

  view.title = UI.Line(frame, "GameFontNormalLarge", x + 2, -2, wide - 190)
  view.invite = UI.Button(frame, "Invite", x + wide - 182, 0, 52, function() InviteUnit(current) end, "quiet", 20)
  UI.Tip(view.invite, "Invite", "Into your group.")
  view.build = UI.Button(frame, "Their build", x + wide - 127, 0, 74, function() BN.Live.Open(current) end, "quiet", 20)
  UI.Tip(view.build, "Their build", "Asks what they play: Echoes, talents, gear. Players with Bull Necessities by Moophisto tell everything.")
  view.forget = UI.Button(frame, "Delete", x + wide - 50, 0, 50, function()
    local key = current

    UI.Ask("Delete this talk?", format("Everything that you and %s have written goes away, for good.", key), "Delete it", function()
      Chat.Forget(key)

      drafts[key] = nil

      if current == key then
        current = nil

        for _, one in ipairs(views) do
          one.box:Write("")
        end
      end

      for _, one in ipairs(views) do
        one.filled = false
      end
    end, "Keep it", true)
  end, "quiet", 20)

  local back = UI.Box(frame, x, -24, wide, h - 50)
  local there, talk = pcall(CreateFrame, "ScrollingMessageFrame", nil, back, "BullNecessitiesTalk")

  -- without Chat.xml, long lines aren't indented
  if not there then
    talk = CreateFrame("ScrollingMessageFrame", nil, back)
    talk:SetFontObject(GameFontHighlight)
    talk:SetJustifyH("LEFT")
  end

  view.talk = talk
  view.none = UI.Label(back, "GameFontHighlight", 24, -40, wide - 48, "CENTER")
  view.none:SetTextColor(0.72, 0.67, 0.74)
  talk:SetPoint("TOPLEFT", 7, -6)
  talk:SetWidth(wide - 14)
  talk:SetHeight(h - 62)
  talk:SetFading(false)
  talk:SetMaxLines(400)
  talk:EnableMouse(true)
  talk:EnableMouseWheel(true)

  if talk.SetHyperlinksEnabled then
    talk:SetHyperlinksEnabled(true)
  end

  talk:SetScript("OnHyperlinkClick", function(...) BN.Safe(OnLink, ...) end)
  talk:SetScript("OnMouseWheel", function(self, turn)
    for _ = 1, 3 do
      if turn > 0 then
        self:ScrollUp()
      else
        self:ScrollDown()
      end
    end

    UI.Show(view.down, not self:AtBottom())
  end)
  view.down = UI.Button(back, "", wide - 24, 28 - (h - 50), 20, function()
    talk:ScrollToBottom()
    UI.Show(view.down, false)
  end, "main", 20)
  view.down:SetFrameLevel(talk:GetFrameLevel() + 3)
  UI.Art(view.down, "Down", 5, -5, 10, 10, "OVERLAY"):SetVertexColor(0.2, 0.12, 0.05)
  UI.Tip(view.down, "To the newest line")
  view.box = UI.Input(frame, x, 22 - h, wide - 62, 1000, "", nil, function() Send(view) end)
  view.box:SetHeight(22)
  -- the arrow keys move in the text, and up brings back what you've sent
  view.box:SetAltArrowKeyMode(false)
  view.box:SetHistoryLines(20)
  view.send = UI.Button(frame, "Send", x + wide - 58, 22 - h, 58, function()
    view.box:ClearFocus()
    Send(view)
  end, "main", 22)

  return view
end

-- What's new

local function Other()
  return IsAddOnLoaded("WIM") and true or false
end

-- is the big window open on another page? Its door says how many are new.
local function Busy()
  local big = _G.BullNecessitiesWindow

  return big and big:IsShown() and not big.folded and true or false
end

-- Is a whisper to be seen in here right now, or in a moment? Otherwise the normal chat has to show it, whatever you've ticked.
function Chat.Shows()
  return window ~= nil and window:IsShown() or BN.PageOpen("chat") or BN.opt.chatopen and not Other() and not Busy() and not UnitAffectingCombat("player") or false
end

Chat.OnLine(function(key, line)
  local seen = false

  for _, view in ipairs(views) do
    if Look(view) then
      if key == current and view.key == key and view.filled then
        local day = Day(line.at)

        if day ~= view.day then
          view.day, view.clock = day, nil
          view.talk:AddMessage("|cffd9b877" .. day .. "|r")
        end

        view.talk:AddMessage(Words(key, line, view.clock), 0.98, 0.94, 0.88)
        view.clock = Clock(line.at)
        seen = true
      end
    elseif key == view.key then
      view.filled = false
    end
  end

  if line.who ~= "them" or Chat.IsGroup(key) then
    return
  end

  -- the normal chat makes a sound of its own, as long as it still gets the whispers
  if BN.opt.chatown and Chat.Shows() then
    PlaySound("TellMessage")

    if ChatEdit_SetLastTellTarget then
      ChatEdit_SetLastTellTarget(key, "WHISPER")
    end
  end

  if seen or not BN.opt.chatopen or Other() or window and window:IsShown() or Busy() then
    return
  elseif UnitAffectingCombat("player") then
    waits = waits or key
  else
    BN.Pop(key)
  end
end)

BN.On("PLAYER_REGEN_ENABLED", function()
  local key = waits

  waits = nil

  if key and BN.opt.chatopen and not (window and window:IsShown()) then
    BN.After(1, function() BN.Pop(key) end)
  end
end)

-- The small window

local WIDE, HIGH, FOLDED, BAR = 470, 220, 250, 34

local function Build()
  window = CreateFrame("Frame", "BullNecessitiesChat", UIParent)
  window:SetWidth(WIDE)
  window:SetHeight(HIGH)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:Hide()
  UI.Fill(window, 0.085, 0.065, 0.115, 0.96)
  UI.Edge(window, 0.75)
  -- above the game's own chat
  UI.Place(window, "chat", -262, -32)
  UI.Drag(window, "chat")
  tinsert(UISpecialFrames, "BullNecessitiesChat")

  local body = UI.Body(window)

  UI.Moo(window, 12, 6, -4, 26)
  window.words = UI.Line(window, "GameFontNormal", 38, -11, 190)
  window.wide = UI.Button(body, "Big window", WIDE - 142, -7, 82, function()
    window:Hide()
    BN.OpenPage("chat")
  end, "quiet", 20)

  local close = UI.Button(window, "", 0, 0, 20, function(_, which)
    window:Hide()

    if which == "RightButton" then
      BN.opt.chatopen = false
      BN.Say("Moo Chat doesn't open by itself any more. /bull chat opens it, and its page has the tick.")
    end
  end, "quiet", 20)

  close:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Corner(close, -7, -7)
  UI.Tip(close, "Close", "What was said stays. /bull chat opens it again. For ten minutes the next whisper only brings the bar at the top.\n\nRight-click: it doesn't open by itself any more.")
  UI.Art(close, "Cross", 4, -4, 12, 12, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  UI.Fold(window, FOLDED, BAR, -31, -7, 20)

  local inside = CreateFrame("Frame", nil, body)

  inside:SetPoint("TOPLEFT", 8, -BAR)
  inside:SetWidth(WIDE - 16)
  inside:SetHeight(HIGH - BAR - 8)
  window.view = BN.ChatView(inside, WIDE - 16, HIGH - BAR - 8)
  window:SetScript("OnShow", BN.Changed)
  window:SetScript("OnHide", function()
    closedAt = GetTime()
    BN.Changed()
  end)
end

-- Somebody has whispered: the window comes by itself. In a dungeon or a raid, and when you've just closed it, only its bar comes, which says how many are new.
function BN.Pop(key)
  local small = IsInInstance() or GetTime() - closedAt < QUIET

  if small then
    if not window then
      Build()
    end

    window:Show()
    window:Fold(true)
    BN.Changed()
  else
    BN.OpenTalk(key)
  end
end

-- opens the talk with somebody. page: in the big window when that's where you are
function BN.OpenTalk(key, page)
  if key and not Chat.IsGroup(key) then
    Chat.Begin(key)
  end

  Switch(key or current)

  if page and BN.PageOpen("chat") then
    BN.Changed()
    return
  elseif not window then
    Build()
  end

  window:Show()
  window:Fold(false)
  BN.Changed()
end

-- /bull chat
function BN.ToggleChat(name)
  name = name and Chat.Name(name)

  if name then
    BN.OpenTalk(name)
    window.view.box:SetFocus()
  elseif window and window:IsShown() and not window.folded then
    window:Hide()
  else
    BN.OpenTalk()
  end
end

-- the key: opens it with the one who has written last, ready to answer
function BN.AnswerChat()
  local best

  for _, one in ipairs(Chat.List()) do
    best = best or not one.group and one.key or nil
  end

  BN.OpenTalk(best)
  window.view.box:SetFocus()
end

BN.View(function()
  for _, view in ipairs(views) do
    Refresh(view)
  end

  -- after that, because what you're reading isn't new any more
  local count = Chat.Unread()

  if window and window:IsShown() then
    window.words:SetText("Moo Chat" .. (count > 0 and UI.EMBER .. format("  %d new|r", count) or ""))
  end
end)

-- a click on an item with Shift puts it into the line that you're writing
if ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(text)
    for _, view in ipairs(views) do
      if text and view.box:HasFocus() then
        view.box:Insert(text)

        -- the game thinks that nobody has taken the link, and asks how many of the stack you want
        BN.After(0, function()
          if _G.StackSplitFrame and _G.StackSplitFrame:IsShown() then
            _G.StackSplitFrame:Hide()
          end
        end)
      end
    end
  end)
end

-- The page

local page = { name = "chat", title = "Moo Chat", plain = "whispers, groups", moo = 12, hat = "HatChat", tip =
  "Whispers like in a messenger: one talk per player, with everything that was said before. Guild, group and world chat, too." }
local ticks = {}
local TICKS = { { "chat", "Moo Chat is on", "Without the tick nothing is written down, and no window opens." },
  { "chatopen", "Open by itself when somebody whispers", "The small window. In a fight it waits until that's over." },
  { "chatown", "Take whispers out of the normal chat", "They're only here then. In a fight, and while this window doesn't open by itself, they're in the normal chat, too, so that you never miss one." },
  { "chatgroups", "Guild, group, raid and world chat, too", "What's said there is only kept until you log out." } }

-- how many are new, for the door
page.badge = Chat.Unread

function page.build(frame)
  local high = BN.HIGH - 50

  page.view = BN.ChatView(frame, BN.WIDE, high)

  for index, one in ipairs(TICKS) do
    local tick = UI.Tick(frame, one[2], index > 2 and 282 or 2, -high - 10 - (index - 1) % 2 * 19, 262, function(on) BN.opt[one[1]] = on end)

    UI.Tip(tick, one[2], one[3])
    ticks[#ticks + 1] = { tick, one[1] }
  end

  local small = UI.Button(frame, "Small window", BN.WIDE - 100, -high - 8, 100, function()
    BN.CloseWindow()
    BN.OpenTalk()
  end, "plain", 19)

  UI.Tip(small, "Small window", "The same in a window of its own, that you can have open while you play.")
end

function page.show(key)
  -- the small window shows the same, so it goes. That doesn't count as closing it.
  if window and window:IsShown() then
    local before = closedAt

    window:Hide()
    closedAt = before
  end

  if type(key) == "string" and key ~= "" then
    if not Chat.IsGroup(key) then
      Chat.Begin(key)
    end

    Switch(key)
  end
end

function page.refresh()
  for _, one in ipairs(ticks) do
    one[1]:Set(BN.opt[one[2]])

    -- another addon opens a window already
    if one[2] == "chatopen" then
      one[1]:Usable(not Other())
      one[1].label:SetText(Other() and "WIM opens a window already, so this one doesn't" or TICKS[2][2])
    end
  end

  BN.HeadLine(not BN.opt.chat and "It's off" or current and Chat.IsGroup(current) and "Kept until you log out" or "Kept for 30 days")
end

BN.Page(page)
