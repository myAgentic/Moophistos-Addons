-- Messages that wait for somebody. When a whisper comes back because the player isn't online, Moo Chat asks whether it should go out as soon as he's back, as it is or with other words. Nothing is
-- ever sent that you haven't said yes to. To find out whether he's back it sends a whisper that nobody sees, the kind that addons use among themselves, every now and then: as long as he isn't
-- there the server says so, and that answer is kept out of the chat. A friend who comes online, or a line of his anywhere in the chat, is as good.

local _, BN = ...

local Chat = BN.Chat
local format, lower, match = string.format, string.lower, string.match

local PREFIX = "BNMooLater"
local GAP, EACH = 12, 20                -- seconds between two looks, and until the same player is looked for again
local QUIET = 3.5                       -- so many seconds without a "no", and he's there
local FRESH = 12                        -- seconds in which "not online" belongs to what you've just written
local WHOLE = 0.6                       -- a long message comes back in several parts
local SURE = 8                          -- seconds for the server to say that a message has arrived
local KEEP = 14 * 86400                 -- how long one waits
local PEOPLE, MOST = 20, 12             -- for so many players, and so many for each
local SHOWN = 500                       -- letters of it that the question shows

local Later = {}

BN.Later = Later

local sent = {}                         -- small name -> what you've written, as long as nobody knows whether it has arrived: { { text, at }, ... }
local looks = {}                        -- small name -> { til = the end of a look that's on, hide = until when the server's answer stays out of the chat, next = the next one, fails }
local going = {}                        -- small name -> { one = the message that's on its way, til }
local lookedAt = -99
local mine = false                      -- it's this file that sends right now

-- BN.me.later[name] = { { at = when you wrote it, text }, ... }
local function Store()
  return BN.Under(BN.me, "later")
end

-- all characters of one player are one, see People.lua
local function Key(name)
  return lower(BN.People.Key(name))
end

local function Known(name)
  name = BN.People.Key(name)

  for known, list in pairs(Store()) do
    if lower(known) == lower(name) and list[1] then
      return known, list
    end
  end
end

local function About(name)
  local key = Key(name)

  looks[key] = looks[key] or { hide = -99, next = 0, fails = 0 }

  return looks[key]
end

-- what waits for a player, the oldest first
function Later.For(name)
  return select(2, Known(name)) or {}
end

-- Is this answer of the server only about one of these looks?
function Later.Looking(name)
  local one = looks[Key(name)]

  return one ~= nil and GetTime() < one.hide
end

function Later.Drop(name, at)
  local known, list = Known(name)

  for index = #(list or {}), 1, -1 do
    if not at or list[index].at == at then
      table.remove(list, index)
    end
  end

  if known and not list[1] then
    Store()[known] = nil
  end

  BN.ChatRefill(known)
end

-- texts: what should go out as soon as he's online
function Later.Keep(name, texts)
  local known = Known(name)
  local list = known and Store()[known] or {}
  local people = 0

  for _ in pairs(Store()) do
    people = people + 1
  end

  if not known and people >= PEOPLE or #list + #texts > MOST then
    return BN.Say(#list + #texts > MOST and "More than twelve messages don't wait for one player." or "Messages for twenty players wait already.")
  end

  for index, text in ipairs(texts) do
    -- the time is its number, too
    list[#list + 1] = { at = math.max(time(), list[1] and list[#list].at + 1 or 0), text = text }
  end

  Store()[known or name] = list
  About(name).next = GetTime() + EACH
  Chat.Begin(known or name)
  BN.Say("Your message goes out as soon as %s is online. The talk in Moo Chat takes it back.", known or name)
  BN.ChatRefill(known or name)
end

-- The question

local function Write(name)
  BN.UI.CodeBox(format("A message for %s", name), format("It goes out as soon as %s is back online.", name), nil, "Send it then", function(text)
    local list = Chat.Cut(strtrim((string.gsub(text or "", "%s+", " "))))

    if not list[1] then
      return false
    end

    Later.Keep(name, list)
  end)
end

local function Ask(name, texts, since)
  if BN.opt.offline == "keep" then
    return Later.Keep(name, texts)
  elseif BN.opt.offline ~= "ask" or GetTime() - since > 120 then
    return
  elseif BN.UI.Asking() or UnitAffectingCombat("player") then
    -- one thing at a time, and nothing in the middle of a fight
    BN.After(1, function() Ask(name, texts, since) end)
    return
  end

  local words = table.concat(texts, " ")

  if #words > SHOWN then
    local parts = Chat.Cut(words)

    words = parts[1] .. " " .. parts[2] .. " ..."
  end

  BN.UI.Ask(format("%s isn't online", name), format("Do you want to send this when %s is back online?\n\n\"%s\"", name, words), "Send it then", function(always)
    BN.opt.offline = always and "keep" or BN.opt.offline
    Later.Keep(name, texts)
  end, "Cancel", nil, function(always)
    BN.opt.offline = always and "never" or BN.opt.offline
  end, { "Don't ask me again, for anyone", false }, { "Write a new one", function(always)
    BN.opt.offline = always and "keep" or BN.opt.offline
    Write(name)
  end })
end

function Later.Offer(name, texts)
  if BN.Does("chat") then
    Ask(Known(name) or name, texts, GetTime())
  end
end

-- one of his characters has just come online
function Later.Here(name)
  if Known(name) then
    About(name).next, lookedAt = GetTime() + 2, -99
  end
end

-- What has come back

-- everything that you whisper, in here or in the game's own line
hooksecurefunc("SendChatMessage", function(text, kind, _, to)
  if not mine and kind == "WHISPER" and type(text) == "string" and type(to) == "string" and to ~= "" and BN.ready and BN.Does("chat") then
    local key = lower(to)

    sent[key] = sent[key] or {}
    table.insert(sent[key], { text = text, at = GetTime() })
  end
end)

local function Fresh(name)
  local list = {}

  for _, one in ipairs(sent[lower(name)] or {}) do
    list[#list + 1] = GetTime() - one.at < FRESH and one.text or nil
  end

  return list
end

BN.On("CHAT_MSG_SYSTEM", function(text)
  local name = BN.Channel.NotThere(text)
  local key, small = name and Key(name), name and lower(name)

  if not name then
    -- a friend or somebody of your guild has come online: he's there in a moment
    local friend = ERR_FRIEND_ONLINE_SS and type(text) == "string" and match(text, "|Hplayer:([^:|]+)")

    if friend and Known(friend) and string.find(text, match(ERR_FRIEND_ONLINE_SS, "|h ?([^|%%]+)$") or "\1", 1, true) then
      About(friend).next, lookedAt = GetTime() + 5, -99
    end

    return
  end

  local one, way = looks[key], going[key]

  if one and one.til then
    one.til, one.next, one.hide = nil, GetTime() + EACH, GetTime() + 1
  elseif way then
    -- gone again in the same moment
    going[key], one.fails = nil, one.fails + 1
    one.next, one.hide = GetTime() + math.min(600, 60 * one.fails), GetTime() + 1
  elseif Fresh(name)[1] and not sent[small].asked then
    -- of a very long one the last parts haven't gone out yet, and now they don't
    local rest = Chat.Unsent(BN.People.Key(name))

    sent[small].asked = true
    BN.After(WHOLE, function()
      local list = Fresh(name)

      for _, one in ipairs(rest) do
        list[#list + 1] = one
      end

      sent[small] = nil

      if list[1] and BN.Does("chat") then
        -- is he there with another character?
        BN.People.Instead(name, function(other)
          if other then
            Chat.SendTo(BN.People.Key(name), list)
          else
            Ask(Known(name) or BN.People.Of(name) and BN.People.Key(name) or Chat.Name(name) or name, list, GetTime())
          end
        end)
      end
    end)
  end
end)

-- one that has arrived
BN.On("CHAT_MSG_WHISPER_INFORM", function(_, name)
  local key, small = Key(name or ""), lower(name or "")
  local way = going[key]

  if way then
    going[key] = nil
    Later.Drop(name, way.one.at)
    About(name).fails, About(name).next = 0, GetTime() + 1

    if not Known(name) then
      BN.Say("%s is online, and your message has gone out.", name)
    end
  elseif sent[small] then
    table.remove(sent[small], 1)
  end
end)

local function Go(name)
  local known, list = Known(name)
  local key = Key(name)

  if known and not going[key] then
    going[key] = { one = list[1], til = GetTime() + SURE }
    About(name).til, About(name).hide = nil, GetTime() + SURE
    mine = true
    SendChatMessage(list[1].text, "WHISPER", nil, BN.People.Where(known) or About(name).who or known)
    mine = false
  end
end

-- a line of his: he's there
BN.On("CHAT_MSG_WHISPER", function(_, name)
  if name and Known(name) then
    About(name).next, lookedAt = 0, -99
  end
end)
Chat.OnLine(function(_, line)
  if line.who == "them" and line.name and line.name ~= "" and Known(line.name) then
    About(line.name).next, lookedAt = 0, -99
  end
end)

local function Look()
  local now, best = GetTime(), nil

  for name, list in pairs(Store()) do
    local one, key = About(name), Key(name)

    for index = #list, 1, -1 do
      if time() - list[index].at > KEEP then
        BN.Say("%s hasn't been online for two weeks, so your message is gone: \"%s\"", name, list[index].text)
        table.remove(list, index)
      end
    end

    if not list[1] then
      Store()[name] = nil
    elseif going[key] and now > going[key].til then
      -- neither a yes nor a no. It isn't sent twice.
      Later.Drop(name, going[key].one.at)
      going[key] = nil
    elseif one.til and now > one.til then
      Go(name)
    elseif not one.til and not going[key] and now >= one.next and (not best or one.next < About(best).next) then
      best = name
    end
  end

  if best and now - lookedAt >= GAP then
    local one, list = About(best), BN.People.All(best)

    -- of a player with several characters another one each time
    one.turn = list[1] and (one.turn or 0) % #list + 1 or nil
    one.who = BN.People.Where(best) or one.turn and list[one.turn].name or best
    lookedAt, one.til, one.hide, one.next = now, now + QUIET, now + QUIET + 5, now + EACH
    SendAddonMessage(PREFIX, "?", "WHISPER", one.who)
  end
end

BN.Start(function()
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = BN.Channel.NotThere(text)

    return name ~= nil and Later.Looking(name)
  end)
  BN.After(15, function() BN.Every(1, Look) end)
end)
