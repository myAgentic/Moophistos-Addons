-- One person, many characters. Moo Chat has a talk for each player, and with this it's a talk for each person: what you write goes to the character that's online right now, whatever comes from any of
-- the others lands in the same talk, and all characters of your own have it, too.
--
-- Nobody hears about anybody's characters without a yes. Two players agree on it once: one asks, the other one says yes, and then both know the names of each other's characters on this realm.
-- Each two of them have a secret word of their own, made by chance. Whoever comes online says a sign in the hidden channel that's made of that word and the name of the character, so only the
-- other one can read out of it who that is. And a character only belongs to somebody when it has said such a sign itself. Its name in a list isn't enough.
--
-- For friends without this addon you can type in the names yourself. Then a whisper that nobody sees finds out who of them is online: the server says so when somebody isn't.
--
-- Behind the hidden prefix:  ask;<word>   got;<sign>   yes;<sign>;<names>   no;<sign>   here;<sign>;<names>   who;<sign>   bye;<sign>
-- In the hidden channel:     on;<sign>,<sign>,...;?

local _, BN = ...

local Seal = BN.Seal
local floor, max, min, random = math.floor, math.max, math.min, math.random
local concat, find, format, gmatch, gsub, lower, match, sub = table.concat, string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local PREFIX = "BNMooPeople"
local WORD, SIGN = 12, 7                -- letters of the secret word, and of a sign
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789"
local MOST = 40                         -- so many people
local NAMES = 30                        -- so many characters of each
local ROOM = 190                        -- letters of names in one line
local TRIES = 14                        -- so many characters are looked for at once
local WAIT = 3                          -- seconds until everybody who's there has answered
local HIDE = 6                          -- so long the server's answers about that stay out of the chat
local GOT = 6                           -- seconds for the other one's addon to say that it has the question
local OPEN = 1800                       -- and for the question itself
local NEVER = 30 * 86400                -- after a no nobody can ask again for that long
local PAST = 120 * 86400                -- and so long the word of somebody is kept that it's over with, to tell him
local LINES = 150                       -- of a talk

local People = {}

BN.People = People

local whose = {}                        -- small name -> the person that it belongs to for sure
local on = {}                           -- person -> the character that's online right now
local asked = {}                        -- small name -> { word, at, got, name }: whom you've asked
local asks = {}                         -- small name -> { word, at, name }: who has asked you
local looks = {}                        -- small name -> until when the server's answers about it stay out of the chat
local search                            -- { person, til, left = small name -> true, done = { run, ... } }: a look for one that's online
local signs = {}                        -- word .. name -> its sign

-- { name = the character that the talk is named after, chars = name -> { class, sure = it has said the sign itself, or you've typed it in }, word = the secret, or nil: only typed in, talk, later }
local function List()
  return BN.Under(BN.Under(BN.db, "people"), GetRealmName())
end

local function Sign(word, name)
  local key = word .. ":" .. lower(name)

  signs[key] = signs[key] or sub(Seal.Pack(Seal.Hash(key)), 1, SIGN)

  return signs[key]
end

local function Whisper(name, text)
  SendAddonMessage(PREFIX, text, "WHISPER", name)
end

-- Your own characters on this realm, the one that you're on first, in lines that fit
local function Mine()
  local list, lines, realm = { BN.name }, {}, "-" .. GetRealmName()

  for key in pairs(BN.db.characters) do
    local name = sub(key, -#realm) == realm and sub(key, 1, -#realm - 1)

    if name and name ~= BN.name and name ~= "" then
      list[#list + 1] = name
    end
  end

  local text = ""

  for index = 1, min(#list, NAMES) do
    if #text + #list[index] >= ROOM then
      lines[#lines + 1], text = text, ""
    end

    text = text .. (text ~= "" and "," or "") .. list[index]
  end

  lines[#lines + 1] = text

  return lines
end

-- how: "yes" or "here"
local function Tell(name, how, word)
  for index, names in ipairs(Mine()) do
    Whisper(name, format("%s;%s;%s", index == 1 and how or "here", Sign(word, BN.name), names))
  end
end

-- Who is it?

function People.Of(name)
  return name and whose[lower(name)] or nil
end

-- the name of the talk that a character belongs to
function People.Key(name)
  local person = People.Of(name)

  return person and person.name or name
end

-- the character of that talk that's online right now, or nil when nobody knows
function People.Where(name)
  local person = People.Of(name)

  return person and on[person] or nil
end

-- all characters of a person: { name, class, on, sure }, the one that's online first
function People.All(name)
  local person, list = People.Of(name), {}

  for one, about in pairs(person and person.chars or {}) do
    list[#list + 1] = { name = one, class = about.class or BN.Chat.Class(one), on = on[person] == one, sure = about.sure }
  end

  table.sort(list, function(a, b)
    if a.on ~= b.on then
      return a.on
    end

    return a.name < b.name
  end)

  return list
end

-- has it been agreed on, or is it only typed in?
function People.Agreed(name)
  local person = People.Of(name)

  return person and person.word and true or false
end

local function Know()
  whose = {}

  for _, person in ipairs(List()) do
    for name, about in pairs(person.chars) do
      if about.sure then
        whose[lower(name)] = person
      end
    end
  end
end

local function Refill(person)
  BN.ChatRefill(person.name)
end

-- Another character of a person. sure: it's certain. A name that belongs to somebody else already stays there.
local function Add(person, name, sure)
  name = BN.Chat.Name(name)

  local other = name and whose[lower(name)]

  if not name or name == BN.name or other and other ~= person then
    return false
  end

  local count = 0

  for _ in pairs(person.chars) do
    count = count + 1
  end

  if not person.chars[name] and count >= NAMES then
    return false
  end

  person.chars[name] = person.chars[name] or {}

  if sure and not person.chars[name].sure then
    person.chars[name].sure = true
    whose[lower(name)] = person
    People.Gather(person)
  end

  return true
end

-- All that you've ever written with any of these characters, from any character of yours, comes into one talk.
function People.Gather(person)
  local lines, unread, at, realm = {}, 0, 0, "-" .. GetRealmName()

  local function From(talks, name)
    local talk = type(talks) == "table" and talks[name]

    if type(talk) == "table" and type(talk.lines) == "table" then
      for _, line in ipairs(talk.lines) do
        local when, who, from, text = match(line, "^(%d+)|(%d)@?([^|]*)|(.*)$")

        if when then
          from = from == "" and who == "0" and name ~= person.name and name or from
          lines[#lines + 1] = { tonumber(when), #lines, format("%s|%s%s|%s", when, who, from ~= "" and "@" .. from or "", text) }
        end
      end

      unread, at = unread + (tonumber(talk.unread) or 0), max(at, tonumber(talk.at) or 0)
      talks[name] = nil
    end
  end

  for key, character in pairs(BN.db.characters) do
    if type(character) == "table" and sub(key, -#realm) == realm then
      for name, about in pairs(person.chars) do
        if about.sure then
          From(character.chat, name)
        end
      end
    end
  end

  table.sort(lines, function(a, b)
    if a[1] ~= b[1] then
      return a[1] < b[1]
    end

    return a[2] < b[2]
  end)

  local talk = { at = at > 0 and at or time(), open = true, unread = unread > 0 and unread or nil, class = person.chars[person.name] and person.chars[person.name].class, lines = {} }

  for index = max(1, #lines - LINES + 1), #lines do
    talk.lines[#talk.lines + 1] = lines[index][3]
  end

  BN.Under(BN.me, "chat")[person.name] = talk
  Refill(person)
end

-- A new person, named after this character
local function New(name, word)
  local list = List()
  local person = People.Of(name)

  if not person then
    if #list >= MOST then
      BN.Say("Forty people are the most.")
      return nil
    end

    person = { name = BN.Chat.Name(name) or name, chars = {} }
    list[#list + 1] = person
  end

  person.word = word or person.word
  Add(person, name, true)

  return person
end

-- Who's online?

-- somebody of a person is there
local function Here(person, name)
  if on[person] ~= name then
    on[person] = name
    BN.Later.Here(person.name)
    BN.Changed()
  end

  if search and search.person == person then
    local one = search

    search = nil

    for _, run in ipairs(one.done) do
      BN.Safe(run, name)
    end
  end
end

local function Off(name)
  local person = whose[lower(name)]

  if person and on[person] and lower(on[person]) == lower(name) then
    on[person] = nil
    BN.Changed()
  end
end

-- Is this answer of the server only about one of these looks?
function People.Looking(name)
  return GetTime() < (looks[lower(name)] or -99)
end

local function Found()
  local one = search
  local best

  search = nil

  -- nobody has answered, but the server hasn't said no about these: they're there, without this addon
  for name in pairs(one.left) do
    best = best or one.person.chars[name] and one.person.chars[name].sure and name or nil
  end

  if best then
    on[one.person] = best
    BN.Changed()
  end

  for _, run in ipairs(one.done) do
    BN.Safe(run, best)
  end
end

-- Finds the character that's online, and calls done(name), or done(nil) when none is.
function People.Reach(name, done)
  local person = People.Of(name)

  if not person then
    return done(name)
  elseif on[person] then
    return done(on[person])
  elseif search and search.person == person then
    table.insert(search.done, done)
    return
  elseif search then
    BN.After(0.5, function() People.Reach(name, done) end)
    return
  end

  local now, list = GetTime(), {}

  for one, about in pairs(person.chars) do
    list[#list + 1] = { one, about.seen or 0 }
  end

  table.sort(list, function(a, b) return a[2] > b[2] end)
  search = { person = person, til = now + WAIT, left = {}, done = { done } }

  for index = 1, min(TRIES, #list) do
    local one = list[index][1]

    search.left[one], looks[lower(one)] = true, now + HIDE
  end

  for index = 1, min(TRIES, #list) do
    Whisper(list[index][1], person.word and "who;" .. Sign(person.word, BN.name) or "?")
  end
end

-- the server says that somebody isn't there. Returns true when that was only about a look.
local function NotThere(name)
  Off(name)

  if search then
    for one in pairs(search.left) do
      if lower(one) == lower(name) then
        search.left[one] = nil
      end
    end

    if not next(search.left) then
      Found()
    end
  end
end

-- What you've just written has come back, because that character has left. Is another one of the same person there? done(name or nil)
function People.Instead(name, done)
  local person = People.Of(name)

  if not person then
    return done(nil)
  end

  Off(name)
  People.Reach(name, done)
end

-- Agreeing on it

local function Note(name, text, ...)
  BN.Chat.Note(People.Key(name), format(text, ...))
end

function People.Ask(name)
  local word = {}

  for index = 1, WORD do
    local at = random(1, #ABC)

    word[index] = sub(ABC, at, at)
  end

  asked[lower(name)] = { word = concat(word), at = GetTime(), name = name }
  Whisper(name, "ask;" .. asked[lower(name)].word)
  Note(name, "You've asked %s.", name)
end

-- how it stands with a question of yours: "asked", or nil
function People.Asked(name)
  local one = asked[lower(name or "")]

  return one and GetTime() - one.at < OPEN and "asked" or nil
end

-- the question that somebody has for you, for his talk, or nil
function People.Question(key)
  local one = key and asks[lower(key)]

  return one and GetTime() - one.at < OPEN and one.name or nil
end

function People.Answer(name, yes)
  local one = asks[lower(name)]

  asks[lower(name)] = nil

  if not one or GetTime() - one.at > OPEN then
    BN.Say("That question is over. The button at the top of the talk asks %s yourself.", name)
  elseif yes then
    local person = New(one.name, one.word)

    if person then
      on[person] = one.name
      Tell(one.name, "yes", one.word)
      Note(name, "From now on this talk is with all characters of %s.", name)
    end
  else
    BN.Under(BN.db, "peopleno")[lower(name)] = time()
    Whisper(one.name, "no;" .. Sign(one.word, BN.name))
  end

  BN.ChatRefill(name)
end

-- names: a text with names, typed in by hand
function People.Type(name, names)
  local person, wrong = New(name), {}

  if not person then
    return
  end

  for one in gmatch(names or "", "[^%s,;]+") do
    if not Add(person, one, true) then
      wrong[#wrong + 1] = one
    end
  end

  on[person] = nil
  Refill(person)

  if wrong[1] then
    BN.Say("I couldn't take these: %s.", concat(wrong, ", "))
  end

  return person
end

-- it's over. The talk stays with this character of yours.
function People.Part(name, quiet)
  local person = People.Of(name)

  if not person then
    return
  end

  local list = List()

  for index = #list, 1, -1 do
    if list[index] == person then
      table.remove(list, index)
    end
  end

  if person.word and not quiet then
    -- he hears of it now, or the next time that he comes online
    BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())[person.word] = time()

    if on[person] then
      Whisper(on[person], "bye;" .. Sign(person.word, BN.name))
    end
  end

  on[person] = nil
  Know()
  Refill(person)
end

-- What the others say

local function ByWord(sender, sign)
  for _, person in ipairs(List()) do
    if person.word and Sign(person.word, sender) == sign then
      return person
    end
  end
end

-- a character that knows the word is one of theirs for sure
local function Sure(person, sender)
  if not Add(person, sender, true) then
    return false
  end

  person.chars[BN.Chat.Name(sender) or sender].seen = time()
  Here(person, sender)

  return true
end

local SAYS = {
  ask = function(sender, word)
    local known, no = People.Of(sender), BN.Under(BN.db, "peopleno")[lower(sender)]

    if #word ~= WORD or find(word, "[^%w]") or not BN.Does("chat") or no and time() - no < NEVER then
      return
    elseif known and known.word then
      -- one of theirs already, so they've only lost what was agreed on
      known.word, on[known] = word, sender
      Tell(sender, "yes", word)
      return
    end

    local new = not People.Question(sender)

    asks[lower(sender)] = { word = word, at = GetTime(), name = sender }
    Whisper(sender, "got;" .. Sign(word, BN.name))

    if new then
      BN.Chat.Poke(sender)
      BN.Say("%s would like to reach you on all of your characters. The question is in Moo Chat.", sender)
    end

    BN.ChatRefill(sender)
  end,
  got = function(sender, sign)
    local one = asked[lower(sender)]

    if one and Sign(one.word, sender) == sign then
      one.got = true
    end
  end,
  yes = function(sender, sign, names)
    local one = asked[lower(sender)]

    if not one or Sign(one.word, sender) ~= sign then
      return
    end

    asked[lower(sender)] = nil

    local person = New(sender, one.word)

    if person then
      for name in gmatch(names, "[^,]+") do
        Add(person, name)
      end

      Sure(person, sender)
      Tell(sender, "here", one.word)
      Note(sender, "%s has said yes. From now on this talk is with all characters of %s.", sender, sender)
      Refill(person)
    end
  end,
  no = function(sender, sign)
    local one = asked[lower(sender)]

    if one and Sign(one.word, sender) == sign then
      asked[lower(sender)] = nil
      Note(sender, "%s has said no.", sender)
    end
  end,
  here = function(sender, sign, names)
    local person = ByWord(sender, sign)

    if person and Sure(person, sender) then
      for name in gmatch(names, "[^,]+") do
        Add(person, name)
      end
    end
  end,
  who = function(sender, sign)
    local person = ByWord(sender, sign)

    if person and Sure(person, sender) then
      Tell(sender, "here", person.word)
    end
  end,
  bye = function(sender, sign)
    local person = ByWord(sender, sign)

    if person then
      Note(sender, "This talk is only with %s again.", person.name)
      People.Part(person.name, true)
    end
  end }

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix == PREFIX and way == "WHISPER" and BN.ready and type(sender) == "string" and sender ~= "" and sender ~= BN.name then
    local word, sign, rest = match(text or "", "^(%a+);([^;]*);?(.*)$")

    if word and SAYS[word] then
      SAYS[word](sender, sign, rest)
      BN.Changed()
    end
  end
end)

BN.On("CHAT_MSG_SYSTEM", function(text)
  local name = BN.ready and BN.Channel.NotThere(text)

  if name then
    NotThere(name)
  end
end)

-- a line of theirs says where they are, too
BN.On("CHAT_MSG_WHISPER", function(_, name)
  local person = BN.ready and People.Of(name)

  if person then
    Here(person, name)
  end
end)

-- somebody has left the hidden channel, so he's offline or on another character
BN.On("CHAT_MSG_CHANNEL_LEAVE", function(_, sender, _, channel, _, _, _, _, name)
  if BN.ready and sender and (lower(name or "") == "mooherd" or find(lower(channel or ""), "mooherd", 1, true)) then
    Off(sender)
  end
end)

-- the signs of those who have just come online
local function Signs(rest, sender)
  local list = match(rest, "^([^;]+);")

  for sign in gmatch(list or "", "[^,]+") do
    local person = ByWord(sender, sign)

    if person and Sure(person, sender) then
      Tell(sender, "here", person.word)
    elseif not person then
      for word in pairs(BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())) do
        if Sign(word, sender) == sign then
          Whisper(sender, "bye;" .. Sign(word, BN.name))
        end
      end
    end
  end
end

local said = false

local function Say()
  local list, lines = {}, {}

  for _, person in ipairs(List()) do
    if person.word then
      list[#list + 1] = Sign(person.word, BN.name)
    end
  end

  while list[1] do
    local part = {}

    while list[1] and #part < 25 do
      part[#part + 1] = table.remove(list, 1)
    end

    MooHerd:Tell("on;" .. concat(part, ",") .. ";?")
  end
end

-- Talks and messages that wait belong to the person, so that all of your characters have them. While you play they lie with those of this character, where Moo Chat looks for them.
local function Bring()
  for index = #List(), 1, -1 do
    local person = List()[index]

    if type(person) ~= "table" or type(person.name) ~= "string" or type(person.chars) ~= "table" then
      table.remove(List(), index)
    else
      BN.Under(BN.me, "chat")[person.name] = type(person.talk) == "table" and person.talk or BN.Under(BN.me, "chat")[person.name]
      BN.Under(BN.me, "later")[person.name] = type(person.later) == "table" and person.later[1] and person.later or nil
      person.talk, person.later = nil, nil
    end
  end

  Know()

  for list, long in pairs({ [BN.Under(BN.db, "peopleno")] = NEVER, [BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())] = PAST }) do
    for key, at in pairs(list) do
      list[key] = time() - (tonumber(at) or 0) < long and at or nil
    end
  end
end

BN.On("PLAYER_LOGOUT", function()
  if BN.ready then
    for _, person in ipairs(List()) do
      person.talk, person.later = BN.Under(BN.me, "chat")[person.name], BN.Under(BN.me, "later")[person.name]
      BN.me.chat[person.name], BN.me.later[person.name] = nil, nil
    end
  end
end)

BN.Start(function()
  Bring()
  MooHerd:Listen("on", Signs)
  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = BN.Channel.NotThere(text)

    return name ~= nil and People.Looking(name)
  end)
  BN.Every(0.5, function()
    local now = GetTime()

    if MooHerd:Inside() and not said then
      said = true
      Say()
    elseif not MooHerd:Inside() then
      said = false
    end

    if search and now > search.til then
      Found()
    end

    for key, one in pairs(asked) do
      if not one.got and not one.told and now - one.at > GOT then
        one.told = true
        asked[key] = nil
        Note(one.name, "%s's addon doesn't answer. Both of you need Bull Necessities by Moophisto 1.3.3 or newer for this. Or type the names in yourself, with the button at the top.", one.name)
        BN.Changed()
      end
    end
  end)
end)
