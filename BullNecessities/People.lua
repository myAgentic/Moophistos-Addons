-- One person, many characters. Moo Chat has a talk for each player, and with this it's a talk for each person: what you write goes to the character that's online right now, whatever comes from any of
-- the others lands in the same talk, and all characters of your own have it, too.
--
-- It goes by itself between players with this addon (Moophisto's order, January 1, 2027: no question any more). As soon as both have written something, both know the names of each other's characters on
-- this realm. So a stranger who only writes to you doesn't learn them. Before the first time the chat says once what others get to see, and one tick in the settings, or /bull alts off, ends it. Whoever
-- had said no to it before that keeps the no. With the tick off one of two players can still ask, and the other one says yes.
--
-- Each two of them have a secret word of their own, made by chance. Whoever comes online says a sign in the hidden channel that's made of that word and the name of the character, so only the
-- other one can read out of it who that is. And a character only belongs to somebody when it has said such a sign itself. Its name in a list isn't enough.
--
-- For friends without this addon you can type in the names yourself. Then a whisper that nobody sees finds out who of them is online: the server says so when somebody isn't.
--
-- Whoever is on the game's own list of ignored players is ignored with all characters that are his for sure, on all of yours. He doesn't hear of it, and his new characters give themselves away with their sign.
--
-- Behind the hidden prefix:  ask;<word>   auto;<word>   got;<sign>   yes;<sign>;<names>   no;<sign>   off;<sign>   here;<sign>;<names>   who;<sign>   bye;<sign>
-- In the hidden channel:     on;<sign>,<sign>,...;?

local _, BN = ...

local Seal = BN.Seal
local floor, max, min, random = math.floor, math.max, math.min, math.random
local byte, concat, find, format, gmatch, gsub, lower, match, sub = string.byte, table.concat, string.find, string.format, string.gmatch, string.gsub, string.lower, string.match, string.sub

local PREFIX = "BNMooPeople"
local WORD, SIGN = 12, 7                -- letters of the secret word, and of a sign
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789"
local MOST = 40                         -- so many people
local NAMES = 30                        -- so many characters of each
local ROOM = 190                        -- letters of names in one line
local TRIES = 14                        -- so many characters are looked for at once
local WAIT = 3                          -- seconds until everybody who's there has answered
local HIDE = 6                          -- so long the server's answers about that stay out of the chat
local ATONCE, STEP = 4, 0.3             -- so many are looked for in the same moment, and seconds between the others: a lot of whispers to nobody at once, and the server throws you out
local CALLED = 20                       -- letters of a name of your own for somebody
local GOT, ONCEMORE = 9, 4              -- seconds for the other one's addon to say that it has the question, and until it's asked once more
local OPEN = 1800                       -- and for the question itself
local NEVER = 30 * 86400                -- after a no nobody can ask again for that long
local PAST = 120 * 86400                -- and so long the word of somebody is kept that it's over with, to tell him
local LINES = 150                       -- of a talk
local FIRST = 8                         -- seconds after the login until the chat says once what this does
local AGAIN = 600                       -- seconds until the same player gets the same offer once more

local People = {}

BN.People = People

local whose = {}                        -- small name -> the person that it belongs to for sure
local on = {}                           -- person -> the character that's online right now
local met = {}                          -- person -> the character that was there last, since you've logged in
local asked = {}                        -- small name -> { word, at, got, name }: whom you've asked
local asks = {}                         -- small name -> { word, at, name }: who has asked you
local offers = {}                       -- small name -> { word, at, name }: whose addon would link with yours by itself. It waits for you to write to him, and for your yes to that.
local offered = {}                      -- small name -> when he got that from you
local looks = {}                        -- small name -> until when the server's answers about it stay out of the chat
local search                            -- { person, til, left = small name -> true, done = { run, ... } }: a look for one that's online
local signs = {}                        -- word .. name -> its sign
local blocked = {}                      -- small name -> what's written down about somebody who's ignored, see Ignored()
local had                               -- small name -> true: whom this character ignores, as far as the game has said it since the login
local tried = {}                        -- small name -> when it was asked whether it really belongs to the one who has it on his list
local heard = {}                        -- signs from the channel that still have to be read: { sender, rest, people, at }
local AFEW = 4                          -- so many people are compared with them at once, that's some work

-- { name = the character that the talk is named after, chars = name -> { class, sure = it has said the sign itself, or you've typed it in }, word = the secret, or nil: only typed in, talk, later }
local function List()
  return BN.Under(BN.Under(BN.db, "people"), GetRealmName())
end

-- Those who are ignored, on all characters of yours: { name = the one on the game's list, by = the character of yours that has it there, person }
local function Ignored()
  return BN.Under(BN.Under(BN.db, "peopleignored"), GetRealmName())
end

-- strange: somebody that you may never hear of again, so it isn't kept
local function Sign(word, name, strange)
  local key = word .. ":" .. lower(name)
  local sign = signs[key] or sub(Seal.Pack(Seal.Hash(key)), 1, SIGN)

  signs[key] = signs[key] or not strange and sign or nil

  return sign
end

local function Whisper(name, text)
  looks[lower(name)] = GetTime() + HIDE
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

-- What you call somebody yourself, for a talk with all characters. Nobody else ever hears of it.
function People.Called(name)
  local person = People.Of(name)

  return person and (person.called or person.name) or name
end

-- called: "" or nil gives him his own name back
function People.Call(name, called)
  local person = People.Of(name)

  if not person then
    return
  end

  -- codes for colors and links have no business in a name
  called = gsub(gsub(gsub(called or "", "|H.-|h(.-)|h", "%1"), "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
  called = strtrim((gsub(gsub(called, "|", ""), "%c", " ")))

  -- and no letter gets cut into halves
  local after = byte(called, CALLED + 1)

  called = sub(called, 1, CALLED)
  called = strtrim(after and after >= 128 and after < 192 and (gsub(called, "[\192-\255][\128-\191]*$", "")) or called)
  person.called = called ~= "" and called ~= person.name and called or nil
  BN.ChatRefill(person.name)
  BN.Changed()
end

-- the names of a person's characters, the one that has been there last first
function People.Last(name)
  local person, list, names = People.Of(name), {}, {}

  for one, about in pairs(person and person.chars or {}) do
    list[#list + 1] = { one, about.seen or 0 }
  end

  table.sort(list, function(a, b)
    if (met[person] == a[1]) ~= (met[person] == b[1]) then
      return met[person] == a[1]
    elseif a[2] ~= b[2] then
      return a[2] > b[2]
    end

    return a[1] < b[1]
  end)

  for index, one in ipairs(list) do
    names[index] = one[1]
  end

  return names
end

-- the character of that talk that's online right now, or nil when nobody knows
function People.Where(name)
  local person = People.Of(name)

  return person and on[person] or nil
end

-- "playing as Milkshake", for somebody who's one talk with all characters, while he's online. "" for everybody else.
function People.As(name)
  local where = People.Where(name)

  return where and BN.Speak("playing as %s", where) or ""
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

function People.Know()
  whose = {}

  for _, person in ipairs(List()) do
    for name, about in pairs(person.chars) do
      if about.sure then
        whose[lower(name)] = person
      end
    end
  end

  blocked = {}

  for _, one in ipairs(Ignored()) do
    for name, about in pairs(one.person.chars) do
      if about.sure then
        blocked[lower(name)] = one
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

    -- this character has been on the list of ignored ones before
    if had and had[lower(name)] then
      BN.After(0.1, People.Ignores)
    end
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

-- Is there room for one more? When there isn't, the one goes that was linked by itself and that you haven't heard of for the longest time. The next talk brings him back.
local function Room()
  local list, old, oldAt = List(), nil, nil

  if #list < MOST then
    return true
  end

  for index, person in ipairs(list) do
    if person.auto and not on[person] then
      local at = 0

      for _, about in pairs(person.chars) do
        at = max(at, about.seen or 0)
      end

      if not old or at < oldAt then
        old, oldAt = index, at
      end
    end
  end

  if old then
    table.remove(list, old)
    People.Know()
  end

  return old ~= nil
end

-- those that it doesn't link with by itself, because that was undone: small name -> when
local function Alone()
  return BN.Under(BN.db, "peoplealone")
end

-- A new person, named after this character
local function New(name, word)
  local list = List()
  local person = People.Of(name)

  if not person then
    if not Room() then
      BN.Say("Forty people are the most.")
      return nil
    end

    person = { name = BN.Chat.Name(name) or name, chars = {} }
    list[#list + 1] = person
  end

  Alone()[lower(name)] = nil
  person.word = word or person.word
  Add(person, name, true)

  return person
end

-- Who's online?

-- somebody of a person is there
local function Here(person, name)
  met[person] = BN.Chat.Name(name) or name
  BN.Meet.Back(name)

  if on[person] ~= name then
    on[person] = name
    BN.Changed()
  end

  BN.Later.Here(person.name)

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
    BN.Meet.Back(best)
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

  local list = People.Last(name)
  local count = min(TRIES, #list)
  local mine = { person = person, til = GetTime() + WAIT + max(0, count - ATONCE) * STEP, left = {}, done = { done } }

  search = mine

  for index = 1, count do
    mine.left[list[index]] = true
  end

  local function Look(index)
    -- it has been found, or the server has said no to it already
    if search == mine and mine.left[list[index]] then
      Whisper(list[index], person.word and "who;" .. Sign(person.word, BN.name) or "?")
    end
  end

  for index = 1, count do
    if index <= ATONCE then
      Look(index)
    else
      BN.After((index - ATONCE) * STEP, function() Look(index) end)
    end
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

local function Word()
  local word = {}

  for index = 1, WORD do
    local at = random(1, #ABC)

    word[index] = sub(ABC, at, at)
  end

  return concat(word)
end

-- The version that he has, when it's too old for this. nil for all others, and when nobody knows.
local function TooOld(name)
  local version = BN.Meet.Has(name)
  local major, minor, patch = match(type(version) == "string" and version or "", "^(%d+)%.?(%d*)%.?(%d*)")

  return major and tonumber(major) * 10000 + (tonumber(minor) or 0) * 100 + (tonumber(patch) or 0) < 10303 and version or nil
end

function People.Ask(name)
  local old = TooOld(name)

  if old then
    Note(name, "%s has version %s, and this takes 1.3.3 or newer. EbonForge updates it with one click.", name, old)
    return
  end

  asked[lower(name)] = { word = Word(), at = GetTime(), name = name }
  Whisper(name, "ask;" .. asked[lower(name)].word)
  Note(name, "You've asked %s.", name)
end

-- how it stands with a question of yours: "asked", or nil
function People.Asked(name)
  local one = asked[lower(name or "")]

  return one and not one.auto and GetTime() - one.at < OPEN and "asked" or nil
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

-- By itself

-- has something of yours gone to him?
local function Wrote(name)
  local talk = BN.Under(BN.me, "chat")[name]

  for _, line in ipairs(type(talk) == "table" and talk.lines or {}) do
    if match(line, "^%d+|(%d)") == "1" then
      return true
    end
  end

  return false
end

local function Fresh(name)
  local one = offers[lower(name)]

  return one and GetTime() - one.at < OPEN and one or nil
end

local NOTE = "From now on this talk goes on with all characters of %s. The button at the top shows them, and undoes it."

-- Somebody has this name on his list, but it hasn't said so itself yet. Then it gets asked, and its sign is the answer. Only once in a while, because anybody can write any name on a list. Returns true when
-- that has just gone out.
local function Claimed(name)
  name = BN.Chat.Name(name) or name

  if GetTime() - (tried[lower(name)] or -AGAIN) < AGAIN then
    return false
  end

  for _, person in ipairs(List()) do
    if person.word and person.chars[name] and not person.chars[name].sure then
      tried[lower(name)] = GetTime()
      Whisper(name, "who;" .. Sign(person.word, BN.name))
      return true
    end
  end

  return false
end

-- after each whisper, and when something new is known about him
local function Along(name)
  if not BN.Does("chat") or People.Of(name) or blocked[lower(name)] then
    return
  elseif Claimed(name) then
    BN.After(WAIT, function() People.Met(name) end)
    return
  elseif Alone()[lower(name)] or not BN.opt.chatall or not BN.db.toldall then
    return
  end

  local mine = Wrote(name)
  local offer = Fresh(name)

  if not mine then
    return
  elseif offer then
    local person = New(offer.name, offer.word)

    offers[lower(name)], asked[lower(name)] = nil, nil

    if person then
      person.auto, on[person] = true, offer.name
      person.chars[BN.Chat.Name(name) or name].seen = time()
      Tell(offer.name, "yes", offer.word)
      Note(name, NOTE, name)
      Refill(person)
    end
  elseif GetTime() - (offered[lower(name)] or -AGAIN) >= AGAIN then
    offered[lower(name)] = GetTime()
    asked[lower(name)] = asked[lower(name)] or { word = Word(), at = GetTime(), name = name, auto = true }
    asked[lower(name)].at = GetTime()
    Whisper(name, "auto;" .. asked[lower(name)].word)
  end
end

-- his addon has shown up
People.Met = Along

-- On or off, in the settings or with /bull alts. Off: those that came by themselves go their own ways again, one after the other, and hear of it. What was agreed on with a question stays.
function People.Switch(yes)
  local list = {}

  BN.opt.chatall = yes

  if yes then
    for _, one in pairs(offers) do
      list[#list + 1] = one.name
    end

    for _, one in ipairs(list) do
      Along(one)
      BN.ChatRefill(People.Key(one))
    end

    return
  end

  for _, person in ipairs(List()) do
    list[#list + 1] = person.auto and person.name or nil
  end

  for index, name in ipairs(list) do
    BN.After((index - 1) * STEP, function()
      if not BN.opt.chatall then
        People.Part(name, nil, true)
      end
    end)
  end
end

-- /bull alts on, off, or nothing: how it is
function People.Command(rest)
  local word = lower(strtrim(rest or ""))

  if word == "on" or word == "off" then
    People.Switch(word == "on")
  end

  BN.Say(BN.opt.chatall and "Talks with players who have this addon go on with all characters, theirs and yours. /bull alts off ends that." or
    "Talks stay between two characters. /bull alts on changes that.")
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

-- it's over. The talk stays with this character of yours. quiet: he knows it already. again: it may come back by itself
function People.Part(name, quiet, again)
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

  -- not again by itself
  for one in pairs(person.chars) do
    Alone()[lower(one)] = not again and time() or nil
    offers[lower(one)] = nil
  end

  if person.word and not quiet then
    -- he hears of it now, or the next time that he comes online
    BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())[person.word] = time()

    if on[person] then
      Whisper(on[person], "bye;" .. Sign(person.word, BN.name))
    end
  end

  on[person] = nil
  People.Know()
  Refill(person)
end

-- Ignoring

-- He's on the game's list with this character, so that holds for all of them
local function Block(name)
  local person, list = People.Of(name), List()

  for index = #list, 1, -1 do
    if list[index] == person then
      table.remove(list, index)
    end
  end

  table.insert(Ignored(), { name = BN.Chat.Name(name) or name, by = BN.name, person = person })
  on[person] = nil

  if search and search.person == person then
    Found()
  end

  for one in pairs(person.chars) do
    offers[lower(one)], asks[lower(one)], asked[lower(one)] = nil, nil, nil
  end

  People.Know()
  Refill(person)
  BN.Say("You ignore %s now, with all characters of this player that I know.", person.name)
end

-- and not any more: it goes on as before
local function Free(one)
  local list = Ignored()

  for index = #list, 1, -1 do
    if list[index] == one then
      table.remove(list, index)
    end
  end

  if Room() then
    table.insert(List(), one.person)
  end

  People.Know()

  if People.Of(one.name) == one.person then
    People.Gather(one.person)
  end
end

-- is this a character of somebody who's ignored with another one?
function People.Blocked(name)
  return name and blocked[lower(name)] ~= nil or false
end

-- "Stop ignoring" on any of his characters
function People.Unblock(name)
  local one = blocked[lower(name)]

  if one then
    Free(one)

    if one.by == BN.name then
      DelIgnore(one.name)
    end
  end
end

-- what the game's list says now
function People.Ignores()
  local now = {}

  for index = 1, GetNumIgnores and GetNumIgnores() or 0 do
    local name = GetIgnoreName(index)

    if name and name ~= "" then
      now[lower(name)] = true

      if People.Of(name) then
        Block(name)
      end
    end
  end

  -- only what has gone since the last time: after a login the list can be empty for a moment
  for name in pairs(had or {}) do
    local one = not now[name] and blocked[name]

    if one and one.by == BN.name and lower(one.name) == name then
      Free(one)
    end
  end

  had = now
end

-- What the others say

local function ByWord(sender, sign)
  for _, person in ipairs(List()) do
    if person.word and Sign(person.word, sender, true) == sign then
      return person
    end
  end
end

-- Is that the sign of somebody who's ignored? Then this character of his is, too.
local function Shut(sender, sign)
  if blocked[lower(sender)] then
    return true
  end

  for _, one in ipairs(Ignored()) do
    if one.person.word and Sign(one.person.word, sender, true) == sign and not whose[lower(sender)] then
      one.person.chars[BN.Chat.Name(sender) or sender] = { sure = true }
      blocked[lower(sender)] = one
      return true
    end
  end

  return false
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

-- For Carry.lua: the secret that you share with whoever has said this sign, and the name of the talk. Or nil, when it isn't for you.
function People.Secret(sender, sign)
  local person = ByWord(sender, sign)

  if person and Sure(person, sender) then
    return person.word, person.name
  end
end

-- the secret of a talk, and the sign that you say with it
function People.Own(name)
  local person = People.Of(name)

  if person and person.word then
    return person.word, Sign(person.word, BN.name)
  end
end

local SAYS = {
  ask = function(sender, word)
    local known, no = People.Of(sender), BN.Under(BN.db, "peopleno")[lower(sender)]

    if #word ~= WORD or find(word, "[^%w]") then
      return
    elseif not BN.Does("chat") or no and time() - no < NEVER then
      -- nobody gets bothered with it, but whoever asks hears why
      Whisper(sender, (BN.Does("chat") and "no;" or "off;") .. Sign(word, BN.name))
      return
    elseif known and known.word then
      -- one of theirs already, so they've only lost what was agreed on
      known.word, on[known] = word, sender
      Tell(sender, "yes", word)
      return
    end

    -- It goes by itself here, so there's no question: now, or as soon as you've written back. Only somebody that you've unlinked yourself has to ask.
    if BN.opt.chatall and not Alone()[lower(sender)] then
      offers[lower(sender)] = { word = word, at = GetTime(), name = sender }
      Whisper(sender, "got;" .. Sign(word, BN.name))
      Along(sender)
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
  auto = function(sender, word)
    local small, known = lower(sender), People.Of(sender)
    local mine = asked[small]

    if #word ~= WORD or find(word, "[^%w]") or not BN.Does("chat") or Alone()[small] then
      return
    elseif known and known.word then
      known.word, on[known] = word, sender
      Tell(sender, "yes", word)
      return
    elseif mine and mine.auto and GetTime() - mine.at < OPEN and lower(BN.name) < small then
      -- both at the same time: the word of the one whose name comes first counts, so he gets yours once more
      Whisper(sender, "auto;" .. mine.word)
      return
    end

    offers[small] = { word = word, at = GetTime(), name = sender }
    Along(sender)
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
      person.auto = one.auto

      for name in gmatch(names, "[^,]+") do
        Add(person, name)
      end

      Sure(person, sender)
      Tell(sender, "here", one.word)
      Note(sender, one.auto and NOTE or "%s has said yes. From now on this talk is with all characters of %s.", sender, sender)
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
  off = function(sender, sign)
    local one = asked[lower(sender)]

    if one and Sign(one.word, sender) == sign then
      asked[lower(sender)] = nil
      Note(sender, "%s has Moo Chat switched off, so this talk can't go on with all characters yet.", sender)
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
      People.Part(person.name, true, true)
    end
  end }

BN.On("CHAT_MSG_ADDON", function(prefix, text, way, sender)
  if prefix == PREFIX and way == "WHISPER" and BN.ready and type(sender) == "string" and sender ~= "" and sender ~= BN.name then
    local word, sign, rest = match(text or "", "^(%a+);([^;]*);?(.*)$")

    if word and SAYS[word] and not Shut(sender, sign) then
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

for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM" }) do
  BN.On(event, function(_, name, _, _, _, flag)
    if BN.ready and name and name ~= "" and name ~= BN.name and flag ~= "GM" and not People.Of(name) then
      BN.After(0.5, function() Along(name) end)
    end
  end)
end

-- somebody has left the hidden channel, so he's offline or on another character
BN.On("CHAT_MSG_CHANNEL_LEAVE", function(_, sender, _, channel, _, _, _, _, name)
  if BN.ready and MooHerd:Somebody(sender) and MooHerd:Gone(sender, channel, name) then
    Off(sender)
  end
end)

-- The signs of those who have just come online. Everybody with this addon says some, and to know whether one is for you each of your people has to be compared with the name. So they wait in a line.
local function Signs(rest, sender)
  local list = match(rest, "^([^;]+);")

  if not list or blocked[lower(sender)] then
    return
  end

  local one = { sender = sender, list = "," .. list .. ",", people = {}, at = 1 }

  -- the one that it most likely is comes first
  one.people[1] = People.Of(sender)

  for _, person in ipairs(List()) do
    if person.word and person ~= one.people[1] then
      one.people[#one.people + 1] = person
    end
  end

  for _, ignored in ipairs(Ignored()) do
    one.people[#one.people + 1] = ignored.person.word and { ignored = true, word = ignored.person.word } or nil
  end

  for word in pairs(BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())) do
    one.people[#one.people + 1] = { bye = true, word = word }
  end

  heard[#heard + 1] = one.people[1] and one or nil
end

local function Read()
  local one, count = heard[1], 0

  while one and count < AFEW do
    local person = one.people[one.at]
    local sign = person and person.word and Sign(person.word, one.sender, true)

    count, one.at = count + 1, one.at + 1

    if sign and find(one.list, "," .. sign .. ",", 1, true) then
      if person.bye then
        Whisper(one.sender, "bye;" .. Sign(person.word, BN.name))
      elseif person.ignored then
        Shut(one.sender, sign)
      elseif ByWord(one.sender, sign) == person and Sure(person, one.sender) then
        Tell(one.sender, "here", person.word)
      end

      one.at = #one.people + 1
    end

    if one.at > #one.people then
      table.remove(heard, 1)
      one = heard[1]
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

  for index = #Ignored(), 1, -1 do
    local one = Ignored()[index]

    if type(one) ~= "table" or type(one.name) ~= "string" or type(one.person) ~= "table" or type(one.person.name) ~= "string" or type(one.person.chars) ~= "table" then
      table.remove(Ignored(), index)
    end
  end

  People.Know()

  for list, long in pairs({ [BN.Under(BN.db, "peopleno")] = NEVER, [Alone()] = PAST, [BN.Under(BN.Under(BN.db, "peoplebye"), GetRealmName())] = PAST }) do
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

BN.On("IGNORELIST_UPDATE", function()
  if BN.ready then
    People.Ignores()
  end
end)

BN.Start(function()
  local start = GetTime()

  Bring()
  MooHerd:Listen("on", Signs)
  People.Ignores()
  BN.Every(0.1, Read)

  -- what the game does with an ignored player, for his other characters. Moo Chat asks these, too.
  for _, event in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL" }) do
    ChatFrame_AddMessageEventFilter(event, function(_, _, _, name)
      return type(name) == "string" and blocked[lower(name)] ~= nil
    end)
  end

  ChatFrame_AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
    local name = BN.Channel.NotThere(text)

    return name ~= nil and People.Looking(name) and not BN.Channel.Owed(name)
  end)
  BN.Every(0.5, function()
    local now = GetTime()

    -- once, and before anybody hears a name
    if not BN.db.toldall and BN.opt.chatall and BN.Does("chat") and now > start + FIRST and not InCombatLockdown() then
      BN.db.toldall = true
      BN.Say("Talks in Moo Chat go on with all characters now. When you and another player with this addon have written to each other, you both see the names of each other's characters on this realm, and who's "
        .. "online with which one. /bull alts off ends that, and so does the tick in the settings.")
    end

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
      if not one.auto and not one.got and not one.more and now - one.at > ONCEMORE then
        one.more = true
        Whisper(one.name, "ask;" .. one.word)
      elseif not one.auto and not one.got and not one.told and now - one.at > GOT then
        one.told = true
        asked[key] = nil
        local version = BN.Meet.Has(one.name)

        if type(version) == "string" then
          Note(one.name, "%s has version %s, but the addon doesn't answer. After an update the game has to be closed and started again, a /reload isn't enough. Or type the names in yourself, with the button at the top.", one.name, version)
        else
          Note(one.name, "%s's addon doesn't answer. Both of you need Bull Necessities by Moophisto 1.3.3 or newer, and after an update the game has to be closed and started again, a /reload isn't enough. Or type the names in yourself, with the button at the top.", one.name)
        end

        BN.Changed()
      end
    end
  end)
end)
