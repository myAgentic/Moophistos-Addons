-- What Moo Chat takes over from the game's own chat: the key that one writes with, the one that answers, "Whisper" in the game's menus, and if you want it all of the chat. Then the game's
-- chat windows are hidden. They go on listening meanwhile, because that's where the tab "Game" has its lines from.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Chat = BN.Chat
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

-- The keys. Whatever you've given to the game's own "Open Chat", "Reply" and "Open Chat Slash" clicks on one of these buttons, as long as the tick is on. The game's key settings stay as they are.

local KEYS = { { "OPENCHAT", "BullNecessitiesEnter" }, { "REPLY", "BullNecessitiesAnswer" }, { "OPENCHATSLASH", "BullNecessitiesSlash" } }
local owner = CreateFrame("Frame")
local given = ""                        -- the keys that they have right now

for index, one in ipairs(KEYS) do
  local button = CreateFrame("Button", one[2], UIParent)

  -- when the key goes down, like in the game
  button:RegisterForClicks("AnyDown")
  button:SetScript("OnClick", function()
    if index == 1 then
      BN.WriteChat(BN.KeyLetters(one[1]))
    elseif index == 2 then
      BN.AnswerChat(BN.KeyLetters(one[1]))
    else
      BN.SlashChat()
    end
  end)
end

-- What the keys for something would write themselves: "r" for R, and nothing for Enter. Whoever opens a line with such a key doesn't want that letter in it.
local function Letters(command)
  local text = ""

  for _, key in ipairs({ GetBindingKey(command) }) do
    text = text .. lower(match(key, "^%u*%-?(.)$") or "")
  end

  return text
end

BN.KeyLetters = Letters

-- what's written on the key that opens it, or nil when there's none
function BN.EnterKey()
  local key = GetBindingKey("OPENCHAT")

  return key and (GetBindingText and GetBindingText(key, "KEY_") or key) or nil
end

function BN.ChatKeys()
  -- the game doesn't let anybody change keys during a fight
  if InCombatLockdown() then
    return
  end

  local list, sign = {}, ""

  for _, one in ipairs(BN.Does("chat") and BN.opt.chatenter and KEYS or {}) do
    for _, key in ipairs({ GetBindingKey(one[1]) }) do
      list[#list + 1] = { key, one[2] }
      sign = sign .. key .. "=" .. one[2] .. ";"
    end
  end

  if sign == given then
    return
  end

  given = sign
  ClearOverrideBindings(owner)

  for _, one in ipairs(list) do
    SetOverrideBindingClick(owner, false, one[1], one[2])
  end
end

-- "Whisper" in the game's menus and lists, and whatever another addon wants to say to somebody

local function Taken()
  return BN.ready and BN.Does("chat") and BN.opt.chatenter
end

-- closes the game's own line again
local function Quit()
  local line = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()

  if line then
    line.setText = 0
    line:SetText("")
    ChatEdit_OnEscapePressed(line)
  end
end

if ChatFrame_SendTell then
  hooksecurefunc("ChatFrame_SendTell", function(name)
    name = Taken() and Chat.Name(name)

    if name then
      Quit()
      BN.WriteTo(name)
    end
  end)
end

-- Ebonhold's windows write the code of an Echo or a boss into the game's own line when you click with Shift. It belongs into the line of Moo Chat then, unless you're writing something in the game's one.
local moving, movedAt = false, nil

-- has one just gone over to Moo Chat? Then the click that brought it is done.
function BN.JustMoved()
  return movedAt == GetTime()
end

-- Is that such a code, and does it belong to Moo Chat? Everything else stays where it is: items, spells and quests, and Echoes for those who write in the game's own chat.
local function Ours(text)
  return not moving and Taken() and match(tostring(text or ""), "^%s*{%a+:[%d:]+}%s*$") ~= nil
end

local function Move(text)
  if not Ours(text) then
    return
  end

  text, moving, movedAt = strtrim(text), true, GetTime()
  Quit()

  -- nobody is there to write to
  if not BN.ChatInsert(text) then
    ChatFrame_OpenChat(text)
  end

  moving = false
end

if ChatFrame_OpenChat then
  hooksecurefunc("ChatFrame_OpenChat", Move)
end

for index = 1, NUM_CHAT_WINDOWS or 1 do
  local line = _G["ChatFrame" .. index .. "EditBox"]

  if line and line.Insert then
    hooksecurefunc(line, "Insert", function(self, text)
      if self:GetText() == text and Ours(text) then
        self:SetText("")
        Move(text)
      end
    end)
  end
end

-- The names of players, quests and achievements the game only puts into its own line. While you're writing in Moo Chat they go there. Says whether that was so.
local function Into(text)
  local box = text and BN.ready and IsModifiedClick("CHATLINK") and not ChatEdit_GetActiveWindow() and BN.ChatFocus()

  if box then
    box:Insert(text)
  end

  return box and true or false
end

if SetItemRef then
  hooksecurefunc("SetItemRef", function(link)
    Into(match(tostring(link or ""), "^player:([^:]+)"))
  end)
end

-- The game has taken the click on a quest or an achievement for "follow this one", so that's taken back.
if QuestLogTitleButton_OnClick then
  hooksecurefunc("QuestLogTitleButton_OnClick", function(self)
    local quest = self:GetID()

    if self.isHeader or not Into(GetQuestLink(quest)) or not IsModifiedClick("QUESTWATCHTOGGLE") then
      return
    elseif IsQuestWatched(quest) then
      RemoveQuestWatch(quest)
    elseif GetNumQuestWatches() < (MAX_WATCHABLE_QUESTS or 25) then
      AddQuestWatch(quest)
    end

    WatchFrame_Update()
    QuestLog_Update()
  end)
end

if WatchFrameLinkButtonTemplate_OnClick then
  hooksecurefunc("WatchFrameLinkButtonTemplate_OnClick", function(self)
    if self.type == "QUEST" then
      Into(GetQuestLink(GetQuestIndexForWatch(self.index)))
    elseif self.type == "ACHIEVEMENT" then
      Into(GetAchievementLink(self.index))
    end
  end)
end

local function Achievements()
  hooksecurefunc("AchievementButton_OnClick", function(self, plain)
    if not plain and Into(GetAchievementLink(self.id)) and IsModifiedClick("QUESTWATCHTOGGLE") then
      AchievementButton_ToggleTracking(self.id)
    end
  end)
end

if _G.AchievementButton_OnClick then
  Achievements()
else
  BN.On("ADDON_LOADED", function(name)
    if name == "Blizzard_AchievementUI" then
      Achievements()
    end
  end)
end

-- An Echo of this addon's own lists, with Shift. Says whether you've clicked with Shift.
function BN.LinkEcho(id, quality)
  if not id or not IsShiftKeyDown() then
    return false
  end

  local code, line = format("{echo:%d:%d}", id, quality or 0), ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()

  if line then
    line:Insert(code)
  elseif not Taken() or not BN.ChatInsert(code) then
    ChatFrame_OpenChat(code)
  end

  return true
end

-- what you say in the game's own line
if ChatEdit_SendText then
  hooksecurefunc("ChatEdit_SendText", function() BN.ChatTyped() end)
end

function BN.TakeWhisper(name, text)
  name = Taken() and Chat.Name(name)

  if name then
    BN.WriteTo(name, text and gsub(text, "\n", " ") or nil)

    return true
  end

  return false
end

-- a line for somebody with an old Frostveil Finder, ready to read and send (Herd.lua)
if MooHerd then
  MooHerd.Draft = BN.TakeWhisper
end

-- Hiding the game's chat. Its windows get a parent that nobody sees. So they stay as they are, and nothing about them is changed in the game's own settings.

local away = CreateFrame("Frame")
local homes = {}                        -- frame -> what it was like before
local hidden = false

away:Hide()

-- Everything in a frame, with the layer and the level of each piece. A frame that gets another parent or another layer takes all of its pieces along into that one.
local function Pieces(frame, list)
  list[#list + 1] = { frame, frame:GetFrameStrata(), frame:GetFrameLevel() }

  for _, piece in ipairs({ frame:GetChildren() }) do
    Pieces(piece, list)
  end

  return list
end

local function Keep(frame)
  if homes[frame] then
    return
  end

  local home = { parent = frame:GetParent(), pieces = Pieces(frame, {}) }

  for index = 1, frame:GetNumPoints() do
    home[index] = { frame:GetPoint(index) }
  end

  homes[frame] = home
end

local function Move(frame, to)
  if not frame or frame:GetParent() == to then
    return
  end

  Keep(frame)
  frame:SetParent(to)
end

local function Home(frame)
  local home = homes[frame]

  homes[frame] = nil
  frame:SetParent(home.parent)

  -- from the outside to the inside
  for _, piece in ipairs(home.pieces) do
    piece[1]:SetFrameStrata(piece[2])
    piece[1]:SetFrameLevel(piece[3])
  end

  if home.moved then
    frame:ClearAllPoints()

    for index = 1, #home do
      frame:SetPoint(unpack(home[index]))
    end
  end
end

-- The game's line stays, for the few commands that only it can do. It lies on top of Moo Chat's own one. Ebonhold puts it below the game's chat again now and then, so this looks every time.
local function Over(line, view)
  Keep(line)

  if line:GetParent() ~= UIParent then
    line:SetParent(UIParent)
  end

  local _, to = line:GetPoint(1)

  if view and (to ~= view.box or line:GetNumPoints() ~= 2) then
    homes[line].moved = true
    line:ClearAllPoints()
    line:SetPoint("LEFT", view.box, "LEFT", -10, 0)
    line:SetPoint("RIGHT", view.send, "RIGHT", 10, 0)
  end
end

local function Line(name)
  local line = _G[name .. "EditBox"]

  if line then
    Over(line, BN.ChatLine())
  end
end

-- It has just opened, for this view of Moo Chat. Its own ground can be gone or black, so it gets one from here, for as long as one writes in it.
local ground

function BN.LineOver(view)
  local line = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()

  if not line then
    return
  end

  Over(line, view)
  line:SetFrameStrata("DIALOG")
  line:SetFrameLevel(20)
  line:SetAlpha(1)

  if not ground then
    ground = CreateFrame("Frame", nil, UIParent)
    ground:SetFrameStrata("DIALOG")
    BN.UI.Fill(ground, 0.03, 0.02, 0.05, 1)
    BN.UI.Edge(ground, 0.75)
    ground:SetScript("OnUpdate", function(self)
      if ChatEdit_GetActiveWindow() == self.line and self.line:IsVisible() then
        return
      end

      self:Hide()

      -- while the game's chat is there, that line belongs to it
      if not BN.ChatOnly() and homes[self.line] then
        Home(self.line)
      end
    end)
  end

  ground.line = line
  ground:SetFrameLevel(10)
  ground:ClearAllPoints()
  ground:SetPoint("TOPLEFT", view.box, -1, 1)
  ground:SetPoint("BOTTOMRIGHT", view.send, 1, -1)
  ground:Show()
end

-- ElvUI has a panel behind the chat at the left, and one at the right for a second window. What's behind the chat goes with it, the line with its numbers below stays.
local function Panel(side)
  local panel = _G[side .. "ChatPanel"]

  if type(panel) == "table" then
    Move(panel.backdrop, away)
    Move(_G[side .. "ChatTab"], away)
  end
end

local function Look()
  local want = BN.ChatOnly()

  if want then
    local right = _G.RightChatPanel

    for _, name in ipairs(CHAT_FRAMES or {}) do
      local tab = _G[name .. "Tab"]

      Line(name)

      if right and _G[name] and _G[name]:GetParent() == right then
        Panel("Right")
      end

      Move(_G[name], away)

      -- the tabs of docked windows belong to the dock
      if tab and (tab:GetParent() == UIParent or right and tab:GetParent() == right) then
        Move(tab, away)
      end
    end

    if _G.ElvUI then
      Panel("Left")
    end

    Move(_G.GeneralDockManager, away)
    Move(_G.ChatFrameMenuButton, away)
    Move(_G.FriendsMicroButton, away)
  elseif hidden then
    -- what belongs into another one of them goes back after that one
    local first, second = {}, {}

    for frame, home in pairs(homes) do
      local list = homes[home.parent] and second or first

      list[#list + 1] = frame
    end

    for _, list in ipairs({ first, second }) do
      for _, frame in ipairs(list) do
        Home(frame)
      end
    end
  end

  hidden = want
end

BN.Start(function()
  BN.ChatKeys()

  -- the game shows its windows again when it reads its settings, and somebody could give a key to something else
  BN.Every(1, function()
    BN.ChatKeys()
    Look()
  end)

  -- with the newer kind of line that's always there it would lie on Moo Chat's own one all the time
  if ChatEdit_DeactivateChat then
    hooksecurefunc("ChatEdit_DeactivateChat", function(line)
      if hidden and line and homes[line] and line:IsShown() then
        line:Hide()
      end
    end)
  end
end)

BN.On("PLAYER_REGEN_ENABLED", BN.ChatKeys)
BN.On("UPDATE_BINDINGS", function()
  if BN.ready then
    BN.ChatKeys()
  end
end)
