-- A message for somebody who's offline. It goes out by itself as soon as he's back, once, with whatever character you play then. With Bull Necessities by Moophisto its Moo Chat does that, and there
-- it stands in the talk with him. Nothing goes out that you haven't written here yourself.

local _, TP = ...

local format, lower, match = string.format, string.lower, string.match

local Channel = TP.Channel
local KEEP = 14 * 86400                 -- seconds that a message waits
local LETTERS = 200
local SURE = 8                          -- seconds for the server to say that it has arrived
local AGAIN = 120                       -- and until the next try when it hasn't

local window
local going                             -- the one that's on its way: { name, til }
local tryAt = {}                        -- name -> when it may be tried again

-- name -> { text, at }
local function Store()
  return TP.realm.later
end

local function Suite()
  local suite = _G.BullNecessities

  return type(suite) == "table" and type(suite.Later) == "function" and type(suite.LaterFor) == "function" and suite or nil
end

-- what waits for this player, or nil
function TP.LaterFor(name)
  local suite = Suite()

  return Store()[name] and Store()[name].text or suite and suite.LaterFor(name) or nil
end

function TP.DropLater(name)
  local suite = Suite()

  Store()[name] = nil

  if suite and suite.LaterFor(name) then
    suite.LaterDrop(name)
  end

  TP.Changed()
end

function TP.KeepLater(name, text)
  text = strtrim((string.gsub(text or "", "%s+", " ")))

  if text == "" then
    return false
  end

  local suite = Suite()

  if not suite or suite.Later(name, text) ~= true then
    Store()[name] = { text = text, at = time() }
    TP.Say("Your message goes out as soon as %s is back online.", name)
  end

  TP.Changed()

  return true
end

-- the small window for writing one. text: what it begins with. away: since when that player is offline
function TP.WriteLater(name, text, away)
  local UI = TP.UI

  if not window then
    window = UI.Popup("TradesmanPanelLater", 420, 178, "")
    window.about = UI.Label(window, "GameFontHighlightSmall", 20, -42, 380)
    window.box = UI.Note(window, 20, -76, 380, 50, LETTERS, function() end)
    window.send = UI.Push(window, "Send it then", 20, -138, 160, function()
      if TP.KeepLater(window.who, window.box:GetText()) then
        window:Hide()
      end
    end)
    UI.Look(window.send, "main")
    UI.Quiet(UI.Push(window, "Cancel", 188, -138, 100, function() window:Hide() end))
  end

  window.who = name
  window.title:SetText(format("A message for %s", name))
  window.about:SetText(format("%s is offline%s. It goes out by itself as soon as they're back, also when you play another of your characters then.", name,
    away and ", last here " .. TP.Ago(away) or ""))
  window.box:Write(text or "")
  window:Show()
  window:Raise()
end

-- The button for a post: what stands on it, and what it does

function TP.ReachWords(post)
  return not post.away and format("Whisper %s", post.who) or TP.LaterFor(post.who) and "Take message back" or "Leave a message"
end

function TP.Reach(post, text)
  if not post.away then
    TP.Whisper(post.who, text)
  elseif TP.LaterFor(post.who) then
    TP.DropLater(post.who)
    TP.Tell(format("Your message for %s doesn't go out.", post.who))
  else
    TP.WriteLater(post.who, text, post.away)
  end
end

-- what stands next to the name of somebody who's offline
function TP.AwayWords(post)
  return format("Offline, last here %s.%s", TP.Ago(post.away), TP.LaterFor(post.who) and " |cff60e070Your message waits for them.|r" or "")
end

-- Sending

local function Go(name)
  local one = Store()[name]

  if one and not going and GetTime() >= (tryAt[name] or 0) then
    going, tryAt[name] = { name = name, til = GetTime() + SURE }, GetTime() + AGAIN
    SendChatMessage(one.text, "WHISPER", nil, name)
  end
end

local function Done(name)
  local text = Store()[name] and Store()[name].text

  going, Store()[name] = nil, nil
  TP.Say("%s is back online, and your message has gone out: \"%s\"", name, text or "")
  TP.Changed()
end

Channel.OnHere(function(name)
  if TP.realm and Store()[name] then
    -- he's just come in, and a moment later he can read it
    TP.After(6, function() Go(name) end)
  end
end)

TP.On("CHAT_MSG_WHISPER_INFORM", function(_, name)
  if going and lower(name or "") == lower(going.name) then
    Done(going.name)
  end
end)
TP.On("CHAT_MSG_SYSTEM", function(text)
  local name = going and Channel.NotThere(text)

  if name and lower(name) == lower(going.name) then
    going = nil
  end
end)

local function Look()
  TP.After(5, Look)

  -- neither a yes nor a no. It isn't sent twice.
  if going and GetTime() > going.til then
    Done(going.name)
  end

  for name, one in pairs(Store()) do
    if time() - one.at > KEEP then
      Store()[name] = nil
      TP.Say("%s hasn't been online for two weeks, so your message is gone: \"%s\"", name, one.text)
    elseif Channel.Here(name) or MooHerd:Uses("T", name) then
      Go(name)
    end
  end
end

TP.OnStart(function()
  for name, one in pairs(Store()) do
    if type(name) ~= "string" or type(one) ~= "table" or type(one.text) ~= "string" or type(one.at) ~= "number" then
      Store()[name] = nil
    end
  end

  TP.After(20, Look)
end)
