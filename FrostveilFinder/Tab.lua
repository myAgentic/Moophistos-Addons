-- The chat tab "Frostveil", where you can read along: every live find is a line that you can click, and people can talk.
-- None of it shows in the General tab.
--
-- The game only delivers a channel that belongs to a chat window. So without the tab the channel sits in the first
-- window, and FilterChat in Channel.lua hides it there.

local _, FF = ...

local lower = string.lower

local NAME = "Frostveil"
local FIRST = 3                         -- 1 is General, 2 the combat log

local adopted                           -- a window of your own that had the channel of an earlier version

local function Frame(window)
  return _G["ChatFrame" .. window]
end

local function Has(window, channel)
  local list = { GetChatWindowChannels(window) }

  -- name, number of its zone, name, number of its zone, ...
  for index = 1, #list, 2 do
    if lower(tostring(list[index])) == lower(channel) then
      return true
    end
  end

  return false
end

-- whether a window is in use, and its name
local function InUse(window)
  local name, _, _, _, _, _, shown = GetChatWindowInfo(window)

  return shown or Frame(window).isDocked, lower(name or "")
end

-- the window with that name, or one of your own that you gave the channel
local function Find(channel)
  local own

  for window = 2, NUM_CHAT_WINDOWS do
    local used, name = InUse(window)

    if used and name == lower(NAME) then
      return window
    elseif used and window >= FIRST and Has(window, channel) then
      own = own or window
    end
  end

  return own or adopted and InUse(adopted) and adopted or nil
end

local function Create()
  local free = false

  for window = FIRST, NUM_CHAT_WINDOWS do
    free = free or not InUse(window)
  end

  -- the game would take the last one, whatever is in it
  if not free then
    return nil
  end

  local before = FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
  local frame = FCF_OpenNewWindow(NAME)

  ChatFrame_RemoveAllMessageGroups(frame)
  ChatFrame_RemoveAllChannels(frame)
  FCF_SelectDockFrame(before)

  return frame:GetID()
end

-- before the channel of an earlier version is left: which of your windows showed it?
function FF.AdoptTab(channel)
  for window = FIRST, NUM_CHAT_WINDOWS do
    if InUse(window) and Has(window, channel) then
      adopted = window
    end
  end
end

-- whether the channel belongs to any chat window
function FF.InWindow(channel)
  for window = 1, NUM_CHAT_WINDOWS do
    if Has(window, channel) then
      return true
    end
  end

  return false
end

-- puts the channel where it belongs; returns the name of the tab if there is one, and whether it is new
function FF.PlaceChannel(channel)
  local found = FF.db.tab and Find(channel)
  local window = found or FF.db.tab and Create()

  if window then
    if not Has(window, channel) then
      ChatFrame_AddChannel(Frame(window), channel)
    end

    if Has(1, channel) then
      ChatFrame_RemoveChannel(DEFAULT_CHAT_FRAME, channel)
    end
  elseif not Has(1, channel) then
    ChatFrame_AddChannel(DEFAULT_CHAT_FRAME, channel)
  end

  return window and GetChatWindowInfo(window) or nil, window and not found
end

function FF.CloseTab(channel)
  local window = Find(channel)

  FF.db.tab = false
  FF.PlaceChannel(channel)

  if window then
    ChatFrame_RemoveChannel(Frame(window), channel)

    -- yours stay, and so does one where you put something else
    if select(2, InUse(window)) == lower(NAME) and not GetChatWindowMessages(window) and not GetChatWindowChannels(window) then
      FCF_Close(Frame(window))
    end
  end
end
