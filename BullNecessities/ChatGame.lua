-- What Moo Chat takes over from the game's own chat: the key that one writes with, the one that answers, "Whisper" in the game's menus, and if you want it all of the chat. Then the game's
-- chat windows are hidden. They go on listening meanwhile, because that's where the tab "Game" has its lines from.

local _, BN = ...

local Chat = BN.Chat
local gsub, lower, match = string.gsub, string.lower, string.match

-- The keys. Whatever you've given to the game's own "Open Chat" and "Reply" clicks on one of these two buttons, as long as the tick is on. The game's key settings stay as they are.

local KEYS = { { "OPENCHAT", "BullNecessitiesEnter" }, { "REPLY", "BullNecessitiesAnswer" } }
local owner = CreateFrame("Frame")
local given = ""                        -- the keys that they have right now

for index, one in ipairs(KEYS) do
  local button = CreateFrame("Button", one[2], UIParent)

  -- when the key goes down, like in the game
  button:RegisterForClicks("AnyDown")
  button:SetScript("OnClick", function()
    if index == 1 then
      BN.WriteChat(BN.KeyLetters(one[1]))
    else
      BN.AnswerChat(BN.KeyLetters(one[1]))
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

  for _, one in ipairs(BN.opt.chat and BN.opt.chatenter and KEYS or {}) do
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
  return BN.ready and BN.opt.chat and BN.opt.chatenter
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

-- Hiding the game's chat. Its windows get a parent that nobody sees. So they stay as they are, and nothing about them is changed in the game's own settings.

local away = CreateFrame("Frame")
local homes = {}                        -- frame -> what it was like before
local hidden = false

away:Hide()

local function Move(frame, to)
  if not frame or frame:GetParent() == to then
    return
  end

  if not homes[frame] then
    local home = { parent = frame:GetParent(), strata = frame:GetFrameStrata(), level = frame:GetFrameLevel() }

    for index = 1, frame:GetNumPoints() do
      home[index] = { frame:GetPoint(index) }
    end

    homes[frame] = home
  end

  frame:SetParent(to)
end

local function Home(frame)
  local home = homes[frame]

  homes[frame] = nil
  frame:SetParent(home.parent)
  frame:SetFrameStrata(home.strata)
  frame:SetFrameLevel(home.level)

  if home.moved then
    frame:ClearAllPoints()

    for index = 1, #home do
      frame:SetPoint(unpack(home[index]))
    end
  end
end

-- the game's line stays, for commands. It lies on top of Moo Chat's own one.
local function Line(name)
  local line, view = _G[name .. "EditBox"], BN.ChatLine()

  if not line then
    return
  end

  Move(line, UIParent)

  if view and homes[line] and homes[line].moved ~= view then
    homes[line].moved = view
    line:ClearAllPoints()
    line:SetPoint("LEFT", view.box, "LEFT", -10, 0)
    line:SetPoint("RIGHT", view.send, "RIGHT", 10, 0)
  end
end

local function Look()
  local want = BN.ChatOnly()

  if want then
    for _, name in ipairs(CHAT_FRAMES or {}) do
      local tab = _G[name .. "Tab"]

      Line(name)
      Move(_G[name], away)

      -- the tabs of docked windows belong to the dock
      if tab and tab:GetParent() == UIParent then
        Move(tab, away)
      end
    end

    Move(_G.GeneralDockManager, away)
    Move(_G.ChatFrameMenuButton, away)
    Move(_G.FriendsMicroButton, away)
  elseif hidden then
    local list = {}

    for frame in pairs(homes) do
      list[#list + 1] = frame
    end

    for _, frame in ipairs(list) do
      Home(frame)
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
