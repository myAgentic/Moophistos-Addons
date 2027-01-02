-- Messages that wait for somebody. When a whisper comes back because the player isn't online, Moo Chat asks whether it should go out as soon as he's back, as it is or with other words. Nothing is
-- ever sent that you haven't said yes to. To find out whether he's back it sends a whisper that nobody sees, the kind that addons use among themselves, every now and then: as long as he isn't
-- there the server says so, and that answer is kept out of the chat. A friend who comes online, or a line of his anywhere in the chat, is as good.
--
-- The server also says "not online" while somebody is in a loading screen, and that happens whenever he changes his Torment or goes into a dungeon. So when he was there a moment ago nobody gets asked:
-- the message goes out again every few seconds for a while. When whispers don't get through at all, it goes another way, see Carry.lua. Only after that he really isn't there.

local _, BN = ...

local Chat = BN.Chat
local format, lower, match, min = string.format, string.lower, string.match, math.min
local max = math.max

local PREFIX = "BNMooLater"
local GAP, EACH = 12, 20                -- seconds between two looks, and until the same player is looked for again
local OFTEN, SELDOM = 6, 300            -- so many looks in a row like that. Then each one waits twice as long as the one before, up to so many seconds.
local QUIET = 3.5                       -- so many seconds without a "no", and he's there
local FRESH = 12                        -- seconds in which "not online" belongs to what you've just written
local WHOLE = 0.6                       -- a long message comes back in several parts
local SURE = 8                          -- seconds for the server to say that a message has arrived
local KEEP = 14 * 86400                 -- how long one waits
local PEOPLE, MOST = 20, 12             -- for so many players, and so many for each
local SHOWN = 500                       -- letters of it that the question shows
local LATELY = 900                      -- whoever was there so many seconds ago is in a loading screen, until it takes too long
local TRIES = { 2, 2, 3, 4, 6, 8 }      -- seconds until each new try then

local Later = {}

BN.Later = Later

local sent = {}                         -- small name -> what you've written, as long as nobody knows whether it has arrived: { { text, at }, ... }
-- small name -> { til = the end of a look that's on, hide = until when the server's answer stays out of the chat, next = the next one, fails, who = the character that it goes to,
-- soon = which of the TRIES comes next, open = true: you haven't been asked yet whether it should wait, carry = true: it's on its way through the hidden channel }
local looks = {}
local there = {}                        -- small name -> when he was there for sure the last time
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

-- how it waits: "soon", "carry" while it goes through the hidden channel, or "later"
function Later.How(name)
  local one = looks[Key(name)]

  return one and Known(name) and (one.carry and "carry" or one.soon and "soon") or "later"
end

local function Seen(name)
  there[Key(name)] = GetTime()
end

-- was he there a moment ago?
function Later.Lately(name)
  return GetTime() - (there[Key(name)] or -LATELY) < LATELY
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
    Store()[known], About(name).open, About(name).soon = nil, nil, nil
  end

  BN.ChatRefill(known)
end

-- onto the list. Returns the name that it's under, or nil when there's no room.
local function Put(name, texts)
  local known = Known(name)
  local list = known and Store()[known] or {}
  local people = 0

  for _ in pairs(Store()) do
    people = people + 1
  end

  if not known and people >= PEOPLE or #list + #texts > MOST then
    BN.Say(#list + #texts > MOST and "More than twelve messages don't wait for one player." or "Messages for twenty players wait already.")
    return nil
  end

  for index, text in ipairs(texts) do
    -- the time is its number, too
    list[#list + 1] = { at = math.max(time(), list[1] and list[#list].at + 1 or 0), text = text }
  end

  Store()[known or name] = list
  Chat.Begin(known or name)

  return known or name
end

-- He's there, or he was a moment ago: tries it again and again, and doesn't wait for a look first
local function Wake(name, after)
  local one = About(name)

  Seen(name)
  one.nos = nil

  if Known(name) and not going[Key(name)] and not one.carry then
    one.soon, one.til, one.next, one.fails = 1, nil, GetTime() + after, 0
    BN.ChatRefill((Known(name)))
  end
end

local function Told(name)
  BN.Say("Your message goes out as soon as %s is online. The talk in Moo Chat takes it back.", name)
end

-- texts: what should go out as soon as he's online
function Later.Keep(name, texts)
  local known = Put(name, texts)

  if not known then
    return
  end

  About(known).open, About(known).next, About(known).nos = nil, GetTime() + EACH, nil

  -- while you've read the question he has come back
  if BN.People.Where(known) then
    Wake(known, 0.5)
  else
    Told(known)
  end

  BN.ChatRefill(known)
end

-- the same for somebody who is most likely in a loading screen. who: the character that it was for.
function Later.Soon(name, texts, who)
  local waited = Known(name) ~= nil
  local known = Put(name, texts)
  local one = known and About(known)

  if not known then
    return
  elseif not waited then
    one.open = true
  end

  one.who = who or one.who

  if not one.soon and not one.carry and not going[Key(known)] then
    one.soon, one.til, one.next, one.fails = 1, nil, GetTime() + TRIES[1], 0
  end

  BN.ChatRefill(known)
end

-- Is something for him on its way right now? Then the next one goes behind it.
function Later.Busy(name)
  return Known(name) ~= nil and Later.How(name) ~= "later"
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

-- one of his characters is there
function Later.Here(name)
  if Later.How(name) == "soon" then
    Seen(name)
    About(name).next = min(About(name).next, GetTime() + 0.5)
  else
    Wake(name, 1)
  end
end

-- It was no loading screen: the question whether it should wait, or what you've chosen for that
local function Settle(name)
  local known, list = Known(name)
  local one = About(name)

  one.soon, one.carry, there[Key(name)] = nil, nil, nil

  if not known then
    return
  elseif not one.open or BN.opt.offline == "keep" then
    one.next = GetTime() + EACH * 2 ^ min(4, one.fails)
    one.fails = one.fails + 1

    if one.open then
      one.open = nil
      Told(known)
    end

    BN.ChatRefill(known)
    return
  end

  local texts = {}

  for index, message in ipairs(list) do
    texts[index] = message.text
  end

  Later.Drop(known)
  Chat.Note(known, format("%s isn't online.", known))
  Ask(known, texts, GetTime())
end

-- Whispers don't get through: one after the other through the hidden channel, if that can be done
local function Around(name)
  local known, list = Known(name)
  local one = About(name)

  if not known then
    one.carry = nil
    return
  elseif not BN.Carry.Can(known, not BN.People.Where(known) and one.who or nil) then
    return Settle(known)
  end

  local message, fresh = list[1], not one.carry

  one.soon, one.carry = nil, true

  if fresh then
    BN.ChatRefill(known)
  end

  BN.Carry.Give(known, message.text, function(ok, who)
    if not ok then
      return Settle(known)
    end

    Seen(known)
    Later.Drop(known, message.at)
    Chat.Went(known, message.text, who)
    Around(known)
  end)
end

-- For somebody whom whispers haven't reached a moment ago, but the hidden channel has
function Later.Around(name, texts)
  local waited, known = Known(name) ~= nil, Put(name, texts)

  if known and not About(known).carry then
    About(known).open = not waited or About(known).open
    Around(known)
  elseif known then
    BN.ChatRefill(known)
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
      Wake(friend, 4)
    end

    return
  end

  local one, way = looks[key], going[key]

  if one and one.til then
    one.nos = (one.nos or 0) + 1
    one.til, one.next, one.hide = nil, GetTime() + min(SELDOM, EACH * 2 ^ max(0, min(9, one.nos - OFTEN))), GetTime() + 1
  elseif way and one.soon then
    -- still in there
    going[key], one.soon, one.hide = nil, one.soon + 1, GetTime() + 1
    one.next = GetTime() + (TRIES[one.soon] or 0)

    if not TRIES[one.soon] then
      Around(name)
    end
  elseif way then
    -- gone again in the same moment
    going[key], one.fails = nil, one.fails + 1
    one.next, one.hide = GetTime() + min(600, 60 * one.fails), GetTime() + 1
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

      if not list[1] or not BN.Does("chat") then
        return
      elseif Later.Lately(name) then
        local known = BN.People.Of(name) and BN.People.Key(name) or Chat.Name(name) or name

        Later.Soon(known, list, name)
        BN.People.Instead(name, function(other)
          if other and lower(other) ~= lower(name) then
            About(known).who = other
            Later.Here(known)
          end
        end)
      else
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

  Seen(name or "")

  if way then
    local open = About(name).open

    going[key] = nil
    Later.Drop(name, way.one.at)
    About(name).fails, About(name).next = 0, GetTime() + 0.4
    About(name).soon = Known(name) and 1 or nil

    -- after a loading screen nobody needs to hear about it
    if not Known(name) and not open then
      BN.Say("%s is online, and your message has gone out.", name)
    end
  elseif sent[small] then
    table.remove(sent[small], 1)
  end

  BN.Carry.Fine(name)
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
    BN.Channel.Settled(BN.People.Where(known) or About(name).who or known)
  end
end

-- a line of his: he's there
BN.On("CHAT_MSG_WHISPER", function(_, name)
  if name and name ~= "" then
    Wake(name, 0)
    BN.Carry.Fine(name)
  end
end)
Chat.OnLine(function(_, line)
  if line.who == "them" and line.name and line.name ~= "" and (Known(line.name) or line.from and not Chat.IsGroup(line.from)) then
    Wake(line.name, 0)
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
    elseif one.carry then
      -- the hidden channel has it
    elseif going[key] and now > going[key].til then
      -- neither a yes nor a no. It isn't sent twice.
      Later.Drop(name, going[key].one.at)
      going[key] = nil
    elseif one.soon then
      if not going[key] and now >= one.next then
        Go(name)
      end
    elseif one.til and now > one.til then
      Go(name)
    elseif not one.til and not going[key] and now >= one.next and (not best or one.next < About(best).next) then
      best = name
    end
  end

  if best and now - lookedAt >= GAP then
    local one, list = About(best), BN.People.Last(best)

    -- of a player with several characters: the one that he has played last every other time, and in between one of the others
    one.turn = (one.turn or 0) + 1
    one.who = BN.People.Where(best) or #list > 1 and (one.turn % 2 == 1 and list[1] or list[(one.turn / 2 - 1) % (#list - 1) + 2]) or list[1] or best
    lookedAt, one.til, one.hide, one.next = now, now + QUIET, now + QUIET + 5, now + EACH
    SendAddonMessage(PREFIX, "?", "WHISPER", one.who)
  end
end

BN.Start(function()
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = BN.Channel.NotThere(text)

    if not name then
      return false
    end

    local owed = BN.Channel.Owed(name)

    -- or it's about somebody in a loading screen, and the talk says how it goes on
    return Later.Looking(name) and not owed or BN.Does("chat") and Fresh(name)[1] ~= nil and Later.Lately(name)
  end)
  BN.After(5, function() BN.Every(0.5, Look) end)
end)
