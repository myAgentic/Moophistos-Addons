-- Moophisto's herd: what all of his addons have in common. How many players use them, who has an old version, a tip for the creator, and where ideas and bugs go.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each of his addons. The first one that loads does the work for all of them, or the newest one if they differ.
--
-- The numbers: an addon can't reach the internet, so everybody with one of these addons is in a hidden chat channel. There each of them says now and
-- then which of the addons they have, and that's how many are there right now. For all players that there have ever been, nobody keeps a list. Every player
-- has a number of their own, made by chance, and from the most unlikely number that anybody has heard of comes a good guess of how many there are. The
-- addons pass that on to each other. Nobody can tell from it who you are.
--
-- Anybody can write into a chat channel, and what gets into these numbers stays there and is passed on. So nobody is believed much alone: a player counts
-- once, heights that nobody has in a world of this size don't count at all, and a long list of numbers only counts where two different players say the same.
--
-- New versions: with its greeting everybody says which version of each addon they have. So whoever has an older one hears from the others that there's a newer one, and can tell
-- friends and guild members with one click when theirs is old. Nothing pops up for that and the chat stays quiet (Moophisto's wish, December 31): there's only a small "!" at the edge of the
-- minimap, one for all of these addons together, and a line at the bottom of their windows.
--
-- Who has which addon: everybody hears it from the greetings, and whoever comes in later gets the names of those who are there from one of the others. That's for the line in a player's
-- tooltip. It's forgotten with the next login.
--
-- Other parts of an addon can have words of their own in the channel: herd:Listen(word, run), herd:Tell(line), and herd:Greet(add, run) for what goes behind the greeting. Whoever doesn't know
-- a word leaves it alone, so older versions get along with newer ones.
--
-- Two rooms: the channel was open to everybody at first, so strangers and other addons could come in and write there. Now there's one with a password, and the open one only stays for those who still have an
-- older version, until UNTIL. Until then everything is said in both, and heard once. The password is in here for everybody to read, so it keeps the room clean, and it's no secret: nothing that has to stay
-- between two players may depend on it. Whoever can't get in there goes on in the open one.
--
-- What's saved with an addon's settings, for EbonForge to show: sketch2 = the numbers for all players so far (sketch without the 2 is from the first version),
-- live = { at, B, C, F, M, T }: how many had each addon the last time that somebody was listening here.

local CreateFrame = MooSize.Frame
local VERSION = 14

local old = _G.MooHerd

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local byte, char, find, format, gsub, lower, match, sub = string.byte, string.char, string.find, string.format, string.gsub, string.lower, string.match, string.sub
local floor, log, max, min, random = math.floor, math.log, math.max, math.min, math.random

local MOO = "Moophisto"                 -- the character that gets the tips
local DISCORD = "ibryguy"               -- Moophisto's name on Discord
local MAILED = 10000                    -- the most gold that a mail can carry
local LINK = "https://github.com/myAgentic/Moophistos-Addons/releases/latest"     -- where the newest versions of all of them are

local HOME = "github.com/myAgentic/Moophistos-Addons"     -- and the page about all of them, with EbonForge. Short, because nobody can click it in the chat.

local CHANNEL, TAG = "MooHerd", "MOO1"
local LOCKED, WORD = "MooHerd2", "HayBeforeNoon"       -- the room with a password. The first one who goes in there makes it, with that word.
local UNTIL = 1801440000                -- February 1, 2027: from then on nobody needs the open one any more
local REFUSED = 15                      -- seconds without an answer until the one with the password counts as shut
local HOME_LASTS = 1800                 -- seconds that somebody counts as being in there after his last line
local JOIN_AFTER, JOIN_LATEST = 25, 60  -- seconds after login. The game and the server bring their own channels first.
local CHANNELS = 10                     -- the game's limit
local BEAT, EACH = 600, 6               -- seconds until somebody says again that they're there: at least the first, and more the more there are
local GAP = 3                           -- seconds between two lines of yours
local SHARE = 60                        -- and between two of the long ones
local PAUSE = 300                       -- nobody has to say the long ones of an addon again before that
local NOTE = 60                         -- and between two notes of how many are there
local LETTERS = { "B", "C", "F", "M", "T" }     -- Bull Necessities, Dungeon Lockout Countdown, Frostveil Finder, MooRanks, the Tradesman Panel
local PARTS = 256                       -- the guess is made from so many numbers
local HALF = 8388608
local TALL = 16                         -- one of 65,536 players has a higher number than that
local EVERYBODY = 50000                 -- more players than that have never been here
local BELIEVED = 60                     -- about so many one player alone can tell you
local FIRST = 500                       -- the first version was out for a day, so it can't know more
local BOTH = 600                        -- seconds in which two lists of different players belong together
local SURE = 540                        -- so long one player alone has to go on about a new version until it's believed
local ROOM, NAMES = 225, 5              -- letters for the names in one line, and so many of those lines at once
local MOST = 2000                       -- names that one can know from others
local LASTS = 7200                      -- seconds that such a name counts
local STALE = 14 * 86400                -- seconds until a new version that nobody speaks of any more is forgotten
local SETTLE = 40                       -- seconds after the login until the "!" may show
local SPOT, ASIDE = 162, 21             -- where the "!" is on the edge of the minimap: an angle, 0 is right and 90 is up. And how far away from the bull, or from the next button that's in its way
local ROUND = 20                        -- how wide it is
local ROWS = 5                          -- so many people with an old version show at once
local SIGN, LISTED = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew", 8   -- the sign for them at the bottom of a window, and so many of their names in its tooltip
local ABC = "ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz0123456789+-*/"      -- no s: a drunken character makes sh out of it

local herd = type(old) == "table" and old or { addons = {}, order = {} }

_G.MooHerd = herd
herd.version = VERSION
herd.words = herd.words or {}           -- word -> run(rest, sender), of the other parts
herd.greets = herd.greets or {}         -- { add() = what goes behind the greeting, run(sender, versions, what theirs has there, ask) }

local addons, order = herd.addons, herd.order    -- letter -> { name, version, public = the version that others hear of, db }
local sketch = {}                       -- letter -> the numbers, 1 to PARTS
local roster = {}                       -- name -> { letters, versions = letter -> version, at }
local known, knows = {}, 0              -- name -> { letters, at }: those that somebody else has told, and how many
local claims = {}                       -- letter -> name -> { version, at, again }: the newest one that somebody knows of, since when, and when it was said last
local newest = {}                       -- letter -> the newest version that's believed
local told = {}                         -- letter -> name -> how many that one has counted, for your first minutes
local lines, troubles = {}, {}
local placed = {}                       -- name -> the number of that player. Whoever comes with another one later isn't counted again.
local views = {}                        -- letter -> name -> { list, at }: the long lists of others
local need = {}                         -- letter -> { left, at }: somebody new wants to hear that list from so many players, and when you say yours
local sent, quiet = {}, {}              -- letter -> your list as you've said it last, and when nobody needed that one any more
local inside, insideAt, startedAt, tryAt, lineAt, beatAt, shareAt, answerAt, answers = false, nil, nil, 0, -99, nil, -999, nil, 0
local newsAt, newsSaid, newsLast = nil, 0, -999  -- when it's your turn to tell somebody about new versions, how many have done it already, and when that was
local whoAt, whoLast = nil, -999        -- when it's your turn to tell somebody who has which addon, and when that was said last
local calm, channels, noteAt = 0, nil, 0
-- the two rooms. at = its number in your list of channels, tryAt = not before that again, asked = when you've knocked the first time
local home, open = { name = LOCKED, word = WORD, tryAt = 0 }, { name = CHANNEL, tryAt = 0 }
local rooms = { home, open }
local athome = {}                       -- name -> when somebody has said something in the one with the password: his lines in the open one are the same
local mine                              -- { place, height }: your own number
local footers = {}

local function Safe(run, ...)
  local ok, problem = pcall(run, ...)

  if not ok then
    geterrorhandler()(problem)
  end

  return ok
end

-- The guess. Each player is a number between 1 and PARTS, and a height: 1 for half of them, 2 for a quarter, 3 for an eighth, and so on. For each number only the
-- highest height counts. This way of counting is known as HyperLogLog.

local function Hash(text)
  local value = 7

  for index = 1, #text do
    value = (value * 131 + byte(text, index)) % 2147483629
  end

  value = value + 1

  for _ = 1, 4 do
    value = value * 48271 % 2147483647
  end

  return value
end

local function Height(value)
  local height = 1

  while value % 2 == 0 and height < 30 do
    value, height = value / 2, height + 1
  end

  return height
end

local function Empty()
  local list = {}

  for index = 1, PARTS do
    list[index] = 0
  end

  return list
end

-- five bits for each number, six in each letter
local function Pack(list)
  local out, value, bits = {}, 0, 0

  for index = 1, PARTS do
    value, bits = value * 32 + min(31, list[index]), bits + 5

    while bits >= 6 do
      local top = 2 ^ (bits - 6)
      local letter = floor(value / top)

      out[#out + 1] = sub(ABC, letter + 1, letter + 1)
      value, bits = value - letter * top, bits - 6
    end
  end

  if bits > 0 then
    local letter = value * 2 ^ (6 - bits)

    out[#out + 1] = sub(ABC, letter + 1, letter + 1)
  end

  return table.concat(out)
end

local WHERE

local function Unpack(text)
  local list, value, bits = {}, 0, 0

  if not WHERE then
    WHERE = {}

    for index = 1, #ABC do
      WHERE[byte(ABC, index)] = index - 1
    end
  end

  if type(text) ~= "string" or #text ~= math.ceil(PARTS * 5 / 6) then
    return nil
  end

  for index = 1, #text do
    local letter = WHERE[byte(text, index)]

    if not letter then
      return nil
    end

    value, bits = value * 64 + letter, bits + 6

    while bits >= 5 and #list < PARTS do
      local top = 2 ^ (bits - 5)
      local number = floor(value / top)

      list[#list + 1], value, bits = number, value - number * top, bits - 5
    end
  end

  return #list == PARTS and list or nil
end

local function Guess(list)
  local sum, none = 0, 0

  for index = 1, PARTS do
    sum, none = sum + 2 ^ -list[index], none + (list[index] == 0 and 1 or 0)
  end

  local guess = 0.7213 / (1 + 1.079 / PARTS) * PARTS * PARTS / sum

  -- for few players it's better to go by the numbers that nobody has
  if guess <= 2.5 * PARTS and none > 0 then
    guess = PARTS * log(PARTS / none)
  end

  return max(1, floor(guess + 0.5))
end

local function Keep(letter)
  for _, one in pairs(addons) do
    one.db.sketch2 = type(one.db.sketch2) == "table" and one.db.sketch2 or {}
    one.db.sketch2[letter] = Pack(sketch[letter])
  end
end

-- One more list, see at the top. Returns whether it lacks something that's known here, and how many different players have said theirs lately.
local function Merge(letter, list, sender)
  local have, said, now = sketch[letter] or Empty(), views[letter] or {}, GetTime()
  local alone, both, count, news, more = {}, {}, 0, false, false

  views[letter], said[sender] = said, { list = list, at = now }

  for name, one in pairs(said) do
    if now - one.at > BOTH then
      said[name] = nil
    else
      count = count + 1
    end
  end

  for index = 1, PARTS do
    local first, second = 0, 0

    for _, one in pairs(said) do
      local height = one.list[index] <= TALL and one.list[index] or 0

      if height > first then
        first, second = height, first
      elseif height > second then
        second = height
      end
    end

    alone[index], both[index] = max(have[index], first), max(have[index], second)
    more = more or have[index] > list[index]
  end

  -- a small number does no harm, so for that one player is enough
  if Guess(alone) <= BELIEVED then
    both = alone
  end

  for index = 1, PARTS do
    news = news or both[index] > have[index]
  end

  if news and Guess(both) <= EVERYBODY then
    sketch[letter] = both
    Keep(letter)
  end

  return more, count
end

local function Count(letter, place, height)
  sketch[letter] = sketch[letter] or Empty()

  if place >= 1 and place <= PARTS and height >= 1 and height <= TALL and sketch[letter][place] < height then
    sketch[letter][place] = height
    Keep(letter)
  end
end

-- Who is there

local function Beat()
  local count = 1

  for _ in pairs(roster) do
    count = count + 1
  end

  return max(BEAT, count * EACH)
end

-- how many have this one right now, you included. It can also be one that you don't have.
local function Living(letter)
  local count, now, long = addons[letter] and 1 or 0, GetTime(), Beat() * 1.7

  for name, one in pairs(roster) do
    if now - one.at > long then
      roster[name] = nil
    elseif find(one.letters, letter, 1, true) then
      count = count + 1
    end
  end

  -- Others have been listening for longer. A big number only counts when two of them say it.
  if now - (insideAt or now) < Beat() * 1.3 then
    local first, second = 0, 0

    for _, number in pairs(told[letter] or {}) do
      first, second = max(first, number), max(second, min(first, number))
    end

    count = max(count, min(first, max(second, BELIEVED)))
  end

  return count
end

function herd:Live(letter)
  return inside and addons[letter] and Living(letter) or nil
end

-- Does this player have it right now? Its version when they've said so themselves, and true when somebody else has.
function herd:Uses(letter, name)
  local now, one = GetTime(), roster[name or ""]

  if name == UnitName("player") then
    return addons[letter] and (addons[letter].public or addons[letter].version) or nil
  elseif one and now - one.at <= Beat() * 1.7 then
    return find(one.letters, letter, 1, true) and (one.versions and one.versions[letter] or true) or nil
  end

  one = known[name or ""]

  return one and now - one.at <= LASTS and find(one.letters, letter, 1, true) and true or nil
end

-- writes down how many there are, for whoever looks into the saved files later
local function Note()
  local live = { at = time() }

  for _, letter in ipairs(LETTERS) do
    live[letter] = Living(letter)
  end

  for _, one in pairs(addons) do
    one.db.live = live
  end
end

function herd:Total(letter)
  return sketch[letter] and max(Guess(sketch[letter]), self:Live(letter) or 1) or nil
end

local function Number(number)
  local text = tostring(number)

  while true do
    local more, changes = gsub(text, "^(%d+)(%d%d%d)", "%1,%2")

    if changes == 0 then
      return text
    end

    text = more
  end
end

function herd:Words(letter)
  local live, total = self:Live(letter), self:Total(letter)
  local db = addons[letter] and addons[letter].db

  if db and db.alone then
    return "You aren't counted"
  end

  return format("%s%s", live and format("|cff60e070%s online|r, ", Number(live)) or "", total and format("%s%s player%s so far", total > 20 and "about " or "", Number(total), total == 1 and "" or "s") or "")
end

-- Versions

local function Parts(version)
  local major, minor, patch = match(version or "", "^(%d+)%.?(%d*)%.?(%d*)")

  return tonumber(major) or 0, tonumber(minor) or 0, tonumber(patch) or 0
end

local function Newer(one, other)
  local a1, a2, a3 = Parts(one)
  local b1, b2, b3 = Parts(other)

  if a1 ~= b1 then
    return a1 > b1
  elseif a2 ~= b2 then
    return a2 > b2
  end

  return a3 > b3
end

-- the newest one that can be downloaded, as far as anybody here knows
local function Best(letter)
  local mine = addons[letter] and (addons[letter].public or addons[letter].version)
  local other = newest[letter]

  return other and (not mine or Newer(other, mine)) and other or mine
end

-- Anybody could make something up. So a version counts when two players know of it or of a newer one, or when one keeps saying it, and never when it's far away from yours.
local function Believe(letter)
  local versions, found = {}, nil
  local major = addons[letter] and Parts(addons[letter].version)

  for _, one in pairs(claims[letter]) do
    if not major or Parts(one.version) <= major + 1 then
      local kind = versions[one.version] or { count = 0 }

      versions[one.version] = kind
      kind.count, kind.sure = kind.count + 1, kind.sure or one.again - one.at >= SURE
    end
  end

  for version, one in pairs(versions) do
    local count = one.count

    for other, two in pairs(versions) do
      count = count + (Newer(other, version) and two.count or 0)
    end

    if (count > 1 or one.sure) and (not found or Newer(version, found)) then
      found = version
    end
  end

  if found and (not newest[letter] or Newer(found, newest[letter])) then
    newest[letter] = found
  end

  local mine = addons[letter]

  -- after the next login it's still known
  if mine and found and Newer(found, mine.version) then
    mine.db.newest, mine.db.newestAt = found, time()
  end
end

-- text: "B1.3,F2.3.1"
local function Claim(sender, text)
  local versions = {}

  for letter, version in string.gmatch(text or "", "([A-Z])(%d+[%d%.]*)") do
    local major, minor, patch = Parts(version)

    if #version <= 8 and major <= 9 and minor <= 99 and patch <= 99 then
      local list = claims[letter] or {}
      local one, now = list[sender], GetTime()

      claims[letter], versions[letter] = list, version

      if not one or Newer(version, one.version) then
        list[sender] = { version = version, at = now, again = now }
      elseif one.version == version then
        one.again = now
      end

      Believe(letter)
    end
  end

  return versions
end

-- An addon with a channel of its own has heard there which version somebody has
function herd:Heard(letter, version, sender)
  if type(version) == "string" and type(sender) == "string" and sender ~= UnitName("player") then
    Claim(sender, letter .. version)
  end
end

-- older versions of the addons call this. It was about windows for new versions, and there are none any more.
function herd:Elsewhere()
end

-- The newer version of an addon of yours that others have, or nil. What's a module of Bull Necessities comes with that one.
function herd:News(letter)
  local one = addons[letter]

  return one and (letter == "B" or not addons.B) and newest[letter] and Newer(newest[letter], one.version) and newest[letter] or nil
end

-- Friends, your guild and your group, by name. Only they're ever mentioned, nobody else.
local friends, friendsAt = {}, nil

local function Friend(name)
  local now = GetTime()

  if not friendsAt or now - friendsAt > 30 then
    friends, friendsAt = {}, now

    for index = 1, GetNumFriends and GetNumFriends() or 0 do
      friends[GetFriendInfo(index) or ""] = true
    end

    for index = 1, IsInGuild and IsInGuild() and GetNumGuildMembers() or 0 do
      friends[GetGuildRosterInfo(index) or ""] = true
    end
  end

  return friends[name] or UnitInParty and UnitInParty(name) or UnitInRaid and UnitInRaid(name) or false
end

-- Those of them who have an old version of something, and whom you haven't told yet: { { name, letter, version, best }, ... }
local function Behind()
  local list, now, long = {}, GetTime(), Beat() * 1.7

  for name, one in pairs(roster) do
    local worst

    for letter, version in pairs(now - one.at <= long and one.versions or {}) do
      local best = Best(letter)

      -- the modules come with the suite. Frostveil Finder goes before the others, because its line tells about the suite, too.
      if best and Newer(best, version) and (letter == "B" or not one.versions.B) and (not worst or letter == "F" or worst ~= "F" and letter < worst) then
        worst = letter
      end
    end

    if worst and Friend(name) then
      local best, told_ = Best(worst), false

      for _, mine in pairs(addons) do
        told_ = told_ or type(mine.db.told) == "table" and mine.db.told[name] == best
      end

      if not told_ then
        list[#list + 1] = { name = name, letter = worst, version = one.versions[worst], best = best }
      end
    end
  end

  table.sort(list, function(a, b) return a.name < b.name end)

  return list
end

-- The channel

-- the game gives the channel's name alone, with its number ("5. MooHerd"), or both, depending on the event
local function Is(room, channel, name)
  return type(name) == "string" and lower(name) == lower(room) or type(channel) == "string" and gsub(lower(channel), "^%d+%.%s*", "") == lower(room)
end

local function Ours(channel, name)
  return Is(CHANNEL, channel, name) or Is(LOCKED, channel, name)
end

function herd:Ours(channel, name)
  return Ours(channel, name)
end

-- Does this line count? Whoever is in both rooms says everything in both of them.
function herd:Takes(sender, channel, name)
  if Is(LOCKED, channel, name) then
    athome[sender] = GetTime()
    return true
  end

  return Is(CHANNEL, channel, name) and not (home.at and athome[sender] and GetTime() - athome[sender] < HOME_LASTS)
end

-- Somebody has left one of the rooms: is he gone? Not when it's only the open one and he's in the other one, too.
function herd:Gone(sender, channel, name)
  if Is(LOCKED, channel, name) then
    athome[sender] = nil
    return true
  end

  return Is(CHANNEL, channel, name) and not (home.at and athome[sender])
end

-- the number of a channel in your list, or nil
local function Index(name)
  local index = GetChannelName(name)

  return type(index) == "number" and index > 0 and index or nil
end

-- where you have to say something so that everybody hears it: the numbers of those of the two rooms that you're in
function herd:Rooms()
  local list = {}

  for _, room in ipairs(rooms) do
    list[#list + 1] = Index(room.name)
  end

  return list
end

-- The names of all channels with a password that these addons go into by themselves: small name -> the password. When the game asks for one of those, nobody gets a window about it, and whoever becomes the owner of
-- one sets the password again. Other parts of an addon can put their own in here.
herd.locks = herd.locks or {}
herd.locks[lower(LOCKED)] = WORD

if not herd.hooked and hooksecurefunc and StaticPopup_Show then
  herd.hooked = true

  hooksecurefunc("StaticPopup_Show", function(which, name)
    if which == "CHAT_CHANNEL_PASSWORD" and type(name) == "string" and herd.locks[gsub(lower(name), "^%d+%.%s*", "")] then
      StaticPopup_Hide(which)
    end
  end)
end

-- what: "OWNER_CHANGED" when somebody has become the owner of a channel
local function Owns(what, sender, channel, name)
  if what ~= "OWNER_CHANGED" or sender ~= UnitName("player") or not SetChannelPassword then
    return
  end

  name = type(name) == "string" and name ~= "" and name or type(channel) == "string" and gsub(channel, "^%d+%.%s*", "") or ""

  if herd.locks[lower(name)] then
    SetChannelPassword(name, herd.locks[lower(name)])
  end
end

-- The game asks every chat filter about every line of every channel, once for each chat window, also when none of them shows that channel. It only finds out after that. And Ebonhold's own chat looks for web
-- addresses in there: with 22 patterns on every line that has a dot in it, and on a long code without a space each of them compares every letter with all of the others. That's a hundredth of a second for one line
-- and one window. The game stutters, and for some players it crashes right in the middle of it (Wow.exe at 00852A91, "Current Addon: ProjectEbonhold", "Current Addon function: gsub"). So the filter that throws
-- our own lines away has to come before all others, and it also takes the long codes of other addons, where the window wouldn't show them anyway.
local CODE = 60                         -- a word of so many letters is a code

local function Code(text)
  for word in string.gmatch(type(text) == "string" and text or "", "%S+") do
    if #word >= CODE then
      return true
    end
  end

  return false
end

-- does this chat window show that channel? The game asks the same, see ChatFrame_MessageEventHandler.
local function Shows(window, name, zone)
  if type(window) ~= "table" or type(window.channelList) ~= "table" then
    return true
  end

  for index, one in pairs(window.channelList) do
    if lower(tostring(one)) == lower(tostring(name or "")) or (tonumber(zone) or 0) > 0 and type(window.zoneChannelList) == "table" and window.zoneChannelList[index] == zone then
      return true
    end
  end

  return false
end

-- herd.asking: Moo Chat asks the filters by itself, for channels that no window of the game shows
local function Sieve(window, _, text, _, _, where, _, _, zone, _, name)
  return Ours(where, name) or not herd.asking and Code(text) and not Shows(window, name, zone)
end

-- puts a chat filter before all others. Those that are put in later come behind it.
function herd:Front(event, filter)
  local list = ChatFrame_GetMessageEventFilters and ChatFrame_GetMessageEventFilters(event)

  if type(list) ~= "table" or list[1] == filter then
    return
  end

  for index, one in ipairs(list) do
    if one == filter then
      table.remove(list, index)
      table.insert(list, 1, filter)
      return
    end
  end
end

local function Letters()
  local list = {}

  for _, letter in ipairs(order) do
    list[#list + 1] = letter .. (addons[letter].public or addons[letter].version)
  end

  return table.concat(list, ",")
end

-- a line, or a function that makes one when it's its turn, or nothing if it isn't needed any more
-- room: only there
local function Say(line, room)
  lines[#lines + 1] = { line = line, room = room }
end

function herd:Tell(line)
  Say(line)
end

function herd:Listen(word, run)
  self.words[word] = run
end

function herd:Greet(add, run)
  table.insert(self.greets, { add = add, run = run })
end

function herd:Inside()
  return inside
end

-- I'm here. ask: tell me what you know, too. room: only for those in that one
local function Hello(ask, room)
  beatAt = GetTime() + Beat() * (0.85 + 0.3 * random())

  -- made when it's its turn, so that it says how things are then
  Say(function()
    local more = ""

    for _, one in ipairs(herd.greets) do
      local text

      Safe(function() text = one.add() end)
      more = more .. (type(text) == "string" and text ~= "" and #text < 60 and gsub(text, "[;?]", "") .. ";" or "")
    end

    return format("hi;%s;%d.%d;%d;%s?", Letters(), mine.place, mine.height, ask and 1 or 0, more)
  end, room)
end

local function Numbers()
  local list = {}

  for _, letter in ipairs(LETTERS) do
    local count = 0

    for _, one in pairs(roster) do
      count = count + (find(one.letters, letter, 1, true) and 1 or 0)
    end

    list[#list + 1] = letter .. count + (addons[letter] and 1 or 0)
  end

  return "n;" .. table.concat(list, ",") .. ";?"
end

-- who has which addon, by what they have: "w;BF;Name,Name;?"
local function Names()
  local groups, now, long, said = { [table.concat(order)] = { UnitName("player") } }, GetTime(), Beat() * 1.7, 0

  for name, one in pairs(roster) do
    if now - one.at <= long and one.letters ~= "" and #name <= 36 then
      groups[one.letters] = groups[one.letters] or {}
      table.insert(groups[one.letters], name)
    end
  end

  for letters, list in pairs(groups) do
    local text = ""

    for index, name in ipairs(list) do
      text = text .. (text ~= "" and "," or "") .. name

      if said < NAMES and (index == #list or #text + #letters + #list[index + 1] > ROOM) then
        Say(format("w;%s;%s;?", letters, text))
        text, said = "", said + 1
      end
    end
  end
end

-- somebody said this list, you or another one
local function Said(letter)
  local one = need[letter]

  if one then
    one.left = one.left - 1

    if one.left < 1 then
      need[letter], quiet[letter] = nil, GetTime()
    end
  end
end

-- the numbers of one addon, when it's your turn
local function Share()
  local now = GetTime()

  if now - shareAt <= SHARE then
    return
  end

  for letter, one in pairs(need) do
    if now >= one.at and sketch[letter] then
      shareAt, sent[letter] = now, Pack(sketch[letter])
      need[letter], quiet[letter] = nil, now

      return Say(format("kk;%s;%s;?", letter, sent[letter]))
    end
  end
end

-- the newest versions of all of them
local function News()
  local list = {}

  for _, letter in ipairs(LETTERS) do
    list[#list + 1] = Best(letter) and letter .. Best(letter) or nil
  end

  return "v;" .. table.concat(list, ",") .. ";?"
end

local heard = {}

function heard.hi(rest, sender)
  local letters, place, height, ask = match(rest, "^([%w%.,]*);(%d+)%.(%d+);(%d);")

  if not letters then
    return
  end

  local versions, old_ = Claim(sender, letters), false

  letters = gsub(letters, "[^A-Z]", "")
  roster[sender] = { letters = letters, versions = versions, at = GetTime() }

  for letter, version in pairs(versions) do
    old_ = old_ or Best(letter) and Newer(Best(letter), version)
  end

  -- Somebody has just come in with an old version. Two of all those who know better say so, whoever is first. When many come in one after the other it's for several of them at once.
  if ask == "1" and old_ then
    newsSaid, newsAt = 0, newsAt or max(GetTime() + 3, newsLast + SHARE) + random() * 25
  end
  placed[sender] = placed[sender] or place .. "." .. height

  for index = 1, #letters do
    local letter = sub(letters, index, index)

    if placed[sender] == place .. "." .. height then
      Count(letter, tonumber(place), tonumber(height))
    end

    -- two of those who are here tell somebody new what they know about each addon
    if ask == "1" and sketch[letter] and not need[letter] then
      need[letter] = { left = 2, at = max(GetTime(), (quiet[letter] or -999) + PAUSE) + 5 + random() * 55 + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0) }
    end
  end

  -- somebody new wants to know. Two of all those who are here answer, whoever is first.
  if ask == "1" then
    answers = 0
  end

  for _, one in ipairs(herd.greets) do
    Safe(one.run, sender, versions, match(rest, "^[^;]*;[^;]*;[^;]*;(.*)$") or "", ask == "1")
  end

  -- and one of them says who has what
  if ask == "1" and not whoAt then
    whoAt = max(GetTime() + 5, whoLast + SHARE) + random() * 30 + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0)
  end

  if ask == "1" and not answerAt then
    local count = 0

    for _ in pairs(roster) do
      count = count + 1
    end

    -- those who have been listening for longer know more, so they go first
    answerAt = GetTime() + 2 + random() * min(40, 4 + count / 2) + (GetTime() - (insideAt or 0) < Beat() * 1.3 and 45 or 0)
  end
end

function heard.w(rest, sender)
  local letters, text = match(rest, "^([A-Z]+);([^;]+);")

  if not letters then
    return
  end

  whoAt, whoLast = nil, GetTime()

  for name in string.gmatch(text, "([^,%s%d]+)") do
    if known[name] or knows < MOST and #name <= 36 then
      knows = knows + (known[name] and 0 or 1)
      known[name] = { letters = letters, at = GetTime() }
    end
  end
end

function heard.v(rest, sender)
  Claim(sender, match(rest, "^([%w%.,]*);"))
  newsSaid, newsLast = newsSaid + 1, GetTime()

  if newsSaid > 1 then
    newsAt = nil
  end
end

function heard.n(rest, sender)
  answers = answers + 1

  if answers > 1 then
    answerAt = nil
  end

  for letter, count in string.gmatch(rest, "([A-Z])(%d+)") do
    told[letter] = told[letter] or {}
    told[letter][sender] = min(5000, tonumber(count))
  end
end

-- the lines with one k are from the first version, which believed everything
function heard.kk(rest, sender)
  local letter, text = match(rest, "^([A-Z]);([^;]+);")
  local list = letter and Unpack(text)

  if list then
    local more, count = Merge(letter, list, sender)

    Said(letter)

    -- It didn't know everything, or nobody else has said the same yet: one more should, but not everybody at once. And nobody says the same thing twice for that.
    if (more or count < 2) and sketch[letter] and not need[letter] and sent[letter] ~= Pack(sketch[letter]) then
      need[letter] = { left = 1, at = GetTime() + 10 + random() * 60 }
    end
  end
end

-- Anybody can write anything into a channel, so a line is looked at before it's read, and when it still breaks something that isn't an error of the addon: nobody gets to see it, and whoever does that again and again isn't
-- listened to for a while. What went wrong is kept for a report.
local LONGEST = 600                     -- letters. The game takes 255, and the server puts something in front.
local STRIKES, DEAF = 5, 1800           -- so many lines of one player may break something, and then nobody listens to him for so many seconds
local JUNK = 10                         -- so many of them are kept
local strikes = {}                      -- name -> { count, untilWhen }

herd.junk = herd.junk or {}             -- { { word, problem, sender, at }, ... }
herd.junked = herd.junked or 0          -- how many there have been

-- Ebonhold's server puts "[Torment IV]" in front of everything that a player on a Torment says, in hidden channels, too. So a line begins where its tag is. Returns the word and the rest, or nil when it isn't one.
function herd:Read(text, tag)
  if type(text) ~= "string" or #text > LONGEST then
    return nil
  end

  local at = find(text, tag .. " ", 1, true)

  if not at or at >= 90 then
    return nil
  end

  -- a tab or a line break is never in a line of ours
  return match((gsub(sub(text, at + #tag + 1), "[%z\1-\31]", " ")), "^(%a+);(.*)$")
end

-- is that a name that somebody can have?
function herd:Somebody(name)
  return type(name) == "string" and name ~= "" and #name <= 48 and not find(name, "[%z\1-\32|;]")
end

-- Hands a line to the one that knows its word. Returns what that one returns, or nil.
function herd:Hand(run, word, rest, sender)
  local one = strikes[sender]

  if one and one.deaf and GetTime() < one.deaf then
    return nil
  end

  local ok, result = pcall(run, rest, sender)

  if ok then
    return result
  end

  one = one and not one.deaf and one or { count = 0 }
  one.count, strikes[sender] = one.count + 1, one
  one.deaf = one.count >= STRIKES and GetTime() + DEAF or nil
  herd.junked = herd.junked + 1
  table.insert(herd.junk, { word = word, problem = tostring(result), sender = sender, at = GetTime() })

  if #herd.junk > JUNK then
    table.remove(herd.junk, 1)
  end

  -- the tests want to see it
  if herd.strict then
    geterrorhandler()(result)
  end
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  if not Ours(channel, name) or not herd:Somebody(sender) or sender == UnitName("player") then
    return
  end

  local word, rest = herd:Read(text, TAG)
  local run = word and (heard[word] or herd.words[word])

  if run and herd:Takes(sender, channel, name) then
    herd:Hand(run, word, rest, sender)
  end
end

local function Channels()
  local list, count = { GetChannelList() }, 0

  for index, value in ipairs(list) do
    count = count + (type(value) == "string" and 1 or 0)
    list[index] = tostring(value)
  end

  return table.concat(list, ","), count
end

-- does nobody of the addons want to be counted?
local function Alone()
  for _, one in pairs(addons) do
    if one.db.alone then
      return true
    end
  end

  return false
end

local function Knock(room, now)
  room.tryAt, room.asked = now + 120, room.asked or now
  JoinChannelByName(room.name, room.word, DEFAULT_CHAT_FRAME:GetID())
end

local function Out(room, now, wait)
  room.tryAt = now + wait
  LeaveChannelByName(room.name)
end

-- into the rooms that you need, and out of the open one when it's over
local function Doors(now)
  local list, count = Channels()
  local over = time() > UNTIL

  calm, channels = list == channels and calm + 1 or 0, list

  if now - startedAt < JOIN_AFTER or calm < 5 and now - startedAt <= JOIN_LATEST then
    return
  elseif home.at and open.at then
    -- it's over, or it takes the last place away from your own channels
    if (over or count >= CHANNELS) and now >= open.tryAt then
      Out(open, now, 600)
    end
  elseif open.at then
    if count < CHANNELS then
      if now >= home.tryAt then
        Knock(home, now)
      end
    elseif over and not open.swapped then
      -- ten channels: this one makes room for the other one
      open.swapped = true
      Out(open, now, REFUSED + 5)
    end
  elseif home.at then
    -- one place has to stay free
    if not over and now >= open.tryAt and count < CHANNELS - 1 then
      Knock(open, now)
    end
  elseif count < CHANNELS then
    if now >= home.tryAt then
      Knock(home, now)

      -- both at once, so that nobody's greeting gets lost in between
      if not over and count < CHANNELS - 1 and now >= open.tryAt then
        Knock(open, now)
      end
    elseif home.asked and now - home.asked > REFUSED and now >= open.tryAt then
      Knock(open, now)
    end
  end
end

local function Work()
  local now, fresh = GetTime(), {}

  for _, room in ipairs(rooms) do
    local index = Index(room.name)

    fresh[room], room.at = index and not room.at, index
  end

  local there = (home.at or open.at) ~= nil

  if there ~= inside then
    inside, insideAt = there, there and now or nil
  end

  if Alone() then
    for _, room in ipairs(rooms) do
      if room.at and now >= room.tryAt then
        Out(room, now, 15)
      end
    end

    return
  end

  for _, room in ipairs(rooms) do
    if fresh[room] then
      Hello(true, room)
    end
  end

  Doors(now)

  if not there or UnitIsAFK("player") then
    return                              -- a line would end it
  end

  if beatAt and now >= beatAt then
    Hello()
  end

  if answerAt and now >= answerAt then
    answerAt = nil

    if now - insideAt > 60 then
      Say(Numbers())
    end
  end

  if newsAt and now >= newsAt then
    newsAt, newsLast = nil, now
    Say(News())
  end

  if whoAt and now >= whoAt then
    whoAt, whoLast = nil, now
    Names()
  end

  -- the others have had a moment to answer
  if now - noteAt > NOTE and now - (insideAt or now) > 90 then
    noteAt = now
    Note()
  end

  Share()

  while lines[1] and now - lineAt >= GAP do
    local one = table.remove(lines, 1)
    local line = one.line

    if type(line) == "function" then
      local made

      Safe(function() made = line() end)
      line = made
    end

    if type(line) == "string" then
      lineAt = now

      for _, room in ipairs(rooms) do
        if room.at and (not one.room or one.room == room) then
          SendChatMessage(TAG .. " " .. line, "CHANNEL", nil, room.at)
        end
      end
    end
  end
end

-- what an addon has saved about all players so far. The numbers of the first version only count when they can be right.
local function Read(db)
  for name, most in pairs({ sketch = FIRST, sketch2 = EVERYBODY }) do
    for known, text in pairs(type(db[name]) == "table" and db[name] or {}) do
      local list = Unpack(text)

      if list and type(known) == "string" and match(known, "^[A-Z]$") then
        for index = 1, PARTS do
          list[index] = list[index] <= TALL and list[index] or 0
        end

        if Guess(list) <= most then
          sketch[known] = sketch[known] or Empty()

          for index = 1, PARTS do
            sketch[known][index] = max(sketch[known][index], list[index])
          end
        end
      end
    end
  end

  db.sketch = nil
end

-- those that an older file of this kind has taken in before this one was there
for _, one in pairs(addons) do
  Read(one.db)
end

-- One of the addons is there. letter: each addon has one of its own. db: a table in what it saves. public: with a version that isn't out yet, the one that is. Others only hear
-- of that one.
function herd:Join(letter, name, version, db, public)
  if addons[letter] then
    return
  end

  addons[letter] = { name = name, version = gsub(version or "1.0", "[^%d%.]", ""), public = public and gsub(public, "[^%d%.]", "") or nil, db = db }

  -- a newer one that somebody has spoken of the last time
  if type(db.newest) == "string" and Newer(db.newest, addons[letter].version) and time() - (tonumber(db.newestAt) or 0) < STALE then
    newest[letter] = newest[letter] and Newer(newest[letter], db.newest) and newest[letter] or db.newest
  else
    db.newest, db.newestAt, db.seen, db.hushed = nil, nil, nil, nil
  end
  order[#order + 1] = letter
  table.sort(order)

  -- one number for all of them, the one that's been there first
  local id

  for _, one in pairs(addons) do
    id = type(one.db.id) == "string" and (not id or one.db.id < id) and one.db.id or id
  end

  id = id or format("%s.%d.%d", UnitGUID("player") or UnitName("player") or "?", time(), random(1, 1000000))

  for _, one in pairs(addons) do
    one.db.id = id
  end

  -- the place comes from the upper part of the number and the height from the lower one, so that they have nothing to do with each other
  local value = Hash(id)

  mine = { place = floor(value / HALF) % PARTS + 1, height = Height(value % HALF) }
  Read(db)
  Count(letter, mine.place, mine.height)
  Keep(letter)

  if inside then
    Hello()                             -- one more of them than a moment ago
  end
end

-- what went wrong, for the text that goes with a bug
function herd:Trouble(letter, text)
  if type(text) == "string" and (not troubles[1] or troubles[1].text ~= text) then
    table.insert(troubles, 1, { letter = letter, text = text, at = time() })
    troubles[4] = nil
  end
end

-- The two small windows

local function Edge(frame, alpha)
  for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local line = frame:CreateTexture(nil, "BORDER")

    line:SetTexture(0.91, 0.6, 0.27, alpha)
    line:SetPoint(side[1])
    line:SetPoint(side[2])
    line:SetWidth(1)
    line:SetHeight(1)
  end
end

-- One of the addons can know other languages: herd.Tongue(text) gives the words for it. Everything here is written in English.
local function Speak(text)
  return type(herd.Tongue) == "function" and herd.Tongue(text) or text
end

local function Label(parent, font, x, y, width, text)
  local label = MooSize.Text(parent, font)

  label:SetPoint("TOPLEFT", x, y)
  label:SetWidth(width)
  label:SetJustifyH("LEFT")
  label:SetText(Speak(text or ""))

  return label
end

local function Window(name, width, height, title)
  local window = CreateFrame("Frame", name, UIParent)

  window:SetWidth(width)
  window:SetHeight(height)
  window:SetPoint("CENTER", 0, 60)
  window:SetFrameStrata("FULLSCREEN_DIALOG")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", function(self) self:StartMoving() end)
  window:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  window:Hide()
  tinsert(type(UIMenus) == "table" and UIMenus or UISpecialFrames, name)

  local back = window:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 1)
  back:SetAllPoints()
  Edge(window, 0.95)
  Label(window, "GameFontNormalLarge", 18, -15, width - 60, title)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  close:SetPoint("TOPRIGHT", 0, 0)
  close:SetScript("OnClick", function() window:Hide() end)

  return window
end

local function Button(parent, text, x, y, width, run)
  local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")

  button:SetWidth(width)
  button:SetHeight(22)
  button:SetPoint("TOPLEFT", x, y)
  button:SetText(Speak(text))
  button:SetScript("OnClick", run)

  return button
end

local boxes = 0

local function Box(parent, x, y, width, text, letters)
  boxes = boxes + 1

  local box = CreateFrame("EditBox", "MooHerdBox" .. boxes, parent, "InputBoxTemplate")

  box:SetWidth(width)
  box:SetHeight(20)
  box:SetPoint("TOPLEFT", x, y)
  box:SetAutoFocus(false)
  box:SetMaxLetters(letters)
  box:SetText(text)
  box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)

  return box
end

local tip, ideas
local atMail, sending = false, nil      -- sending: { to, copper, before, at, asked }

local function Belt()
  local service = type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.ToolbeltService

  if type(service) ~= "table" or type(service.GetState) ~= "function" then
    return nil
  end

  local ok, state = pcall(service.GetState)

  return ok and type(state) == "table" and type(state.owned) == "table" and state.owned.mail and type(service.OpenMailbox) == "function" and service or nil
end

local function TipState(text, bad)
  tip.state:SetText((bad and "|cffff7868" or "|cff60e070") .. Speak(text) .. "|r")
end

local function TipSum()
  return floor(tonumber(tip.gold:GetText()) or 0)
end

local function RefreshTip()
  local gold = TipSum()

  tip.send:SetText(Speak(gold > 0 and format("Send %s gold", Number(gold)) or "Type how much gold"))

  if sending or gold < 1 then
    tip.send:Disable()
  else
    tip.send:Enable()
  end
end

-- nothing else may go out with it, like something that's still in the mail window
local function OnlyGold()
  if ClearSendMail then
    ClearSendMail()
  end

  if SetSendMailCOD then
    SetSendMailCOD(0)
  end

  for index = 1, 12 do
    if GetSendMailItem and GetSendMailItem(index) then
      return false
    end
  end

  return true
end

local function SendTip()
  local job = sending

  if not OnlyGold() then
    sending = nil
    TipState("There's still something in your mail window. Take it out first.", true)

    return RefreshTip()
  end

  job.asked = nil
  job.at, job.before = GetTime(), GetMoney()
  SetSendMailMoney(job.copper)
  SendMail(job.to, "A tip for Moophisto", job.words)
end

local function Send()
  local gold, to = TipSum(), strtrim(tip.to:GetText() or "")

  if sending or gold < 1 then
    return
  elseif to == "" then
    return TipState("Who should get it?", true)
  elseif gold > MAILED then
    return TipState(format("One mail can carry %s gold at the most.", Number(MAILED)), true)
  elseif GetMoney() < gold * 10000 + 30 then
    return TipState("You don't have that much on you.", true)
  end

  local words = strtrim(tip.words:GetText() or "")

  sending = { to = to, copper = gold * 10000, words = words ~= "" and words or "Moo!", at = GetTime() }

  if atMail then
    SendTip()
  elseif Belt() then
    sending.asked = true
    TipState("Opening your Toolbelt's mailbox...")
    pcall(Belt().OpenMailbox)
  else
    sending = nil
    TipState("Go to any mailbox. This window stays open, and then the button works.", true)
  end

  RefreshTip()
end

local function Sent(ok, why)
  local job = sending

  sending = nil

  if ok then
    PlaySound("LOOTWINDOWCOINSOUND")
    TipState(format("%s gold for %s. Thank you! Moo!", Number(job.copper / 10000), job.to))
  else
    TipState(why or "The mail didn't go out, and your gold is still here.", true)
  end

  RefreshTip()
end

-- a mail window with everything filled in but the gold
function herd:Tip()
  if not tip then
    tip = Window("MooHerdTip", 372, 236, "Tip the creator")
    Label(tip, "GameFontHighlightSmall", 18, -42, 336, "Do you like these addons? Moophisto takes tips in gold, by mail. It's a present: everything works the same without it.")
    Label(tip, "GameFontNormalSmall", 18, -84, 60, "To")
    tip.to = Box(tip, 90, -79, 170, MOO, 12)
    Label(tip, "GameFontNormalSmall", 18, -110, 60, "Gold")
    tip.gold = Box(tip, 90, -105, 90, "", 5)
    tip.gold:SetNumeric(true)
    tip.gold:SetScript("OnTextChanged", RefreshTip)
    Label(tip, "GameFontNormalSmall", 18, -136, 60, "Words")
    tip.words = Box(tip, 90, -131, 258, "Thank you!", 200)
    tip.state = Label(tip, "GameFontHighlightSmall", 18, -160, 336)
    tip.send = Button(tip, "Send", 18, -196, 160, Send)
    Button(tip, "Ideas or bugs?", 184, -196, 170, function()
      tip:Hide()
      herd:Ideas()
    end)
    tip:SetScript("OnHide", function() sending = nil end)
  end

  tip.to:SetText(MOO)
  tip.state:SetText("|cffb5ada2" .. Speak(atMail and "" or Belt() and "It goes through your Toolbelt's mailbox." or "You need to be at a mailbox for this.") .. "|r")
  tip:Show()
  tip:Raise()
  RefreshTip()
  tip.gold:SetFocus()
end

-- What an addon wants to add to the text below, like how the last craft went. run returns a few words, or nil.
function herd:Note(letter, run)
  self.notes = self.notes or {}
  self.notes[letter] = run
end

-- a text to paste into Discord, with everything that helps to find a bug
function herd:Report()
  local list = {}

  for _, letter in ipairs(order) do
    list[#list + 1] = addons[letter].name .. " " .. addons[letter].version
  end

  local class = UnitClass("player")
  local text = format("%s | level %d %s | %s", table.concat(list, ", "), UnitLevel("player") or 0, class or "?", GetZoneText() or "?")

  for _, letter in ipairs(order) do
    local run = self.notes and self.notes[letter]
    local ok, words = pcall(run or type, "")

    if run and ok and type(words) == "string" and words ~= "" then
      text = format("%s | %s", text, sub(words, 1, 300))
    end
  end

  for _, one in ipairs(troubles) do
    text = format("%s | error: %s", text, sub(gsub(one.text, "%s+", " "), 1, 200))
  end

  return text
end

local function Copy(box, text)
  box:SetText(text)
  box:SetFocus()
  box:HighlightText()

  if type(_G.CopyToClipboard) == "function" and pcall(_G.CopyToClipboard, text) then
    ideas.state:SetText("|cff60e070" .. Speak("Copied. Paste it with Ctrl+V.") .. "|r")
  else
    ideas.state:SetText("|cff60e070" .. Speak("Press Ctrl+C now, and paste it with Ctrl+V.") .. "|r")
  end
end

function herd:Ideas()
  if not ideas then
    ideas = Window("MooHerdIdeas", 400, 226, "Ideas or bugs?")
    Label(ideas, "GameFontHighlight", 18, -44, 364, "Message Moophisto on Discord. His name there is:")
    ideas.name = Box(ideas, 24, -64, 240, DISCORD, 40)
    Button(ideas, "Copy", 276, -63, 106, function() Copy(ideas.name, DISCORD) end)
    Label(ideas, "GameFontHighlightSmall", 18, -100, 364, "Is something broken? Send this with it, then he knows your versions and what went wrong:")
    ideas.text = Box(ideas, 24, -130, 240, "", 2000)
    Button(ideas, "Copy", 276, -129, 106, function() Copy(ideas.text, herd:Report()) end)
    ideas.state = Label(ideas, "GameFontHighlightSmall", 18, -160, 364)
    Button(ideas, "Tip the creator", 18, -188, 160, function()
      ideas:Hide()
      herd:Tip()
    end)
  end

  ideas.name:SetText(DISCORD)
  ideas.text:SetText(self:Report())
  ideas.text:SetCursorPosition(0)
  ideas.state:SetText("")
  ideas:Show()
  ideas:Raise()
end

-- New versions: what's out, where it is, and who else has an old one

local news
local drafted = {}                      -- name -> the version that a line about it is ready for, and not sent yet

-- remembers that somebody knows about a version, so that nobody hears it twice
local function Told(name, version)
  for _, mine in pairs(addons) do
    mine.db.told = type(mine.db.told) == "table" and mine.db.told or {}
    mine.db.told[name] = version
  end
end

-- Whoever has an old Frostveil Finder without the suite hears of Bull Necessities and EbonForge, too (Moophisto's wish, January 1). That's more than a note about a version, so it's only written into your
-- line: you read it, change it if you want, and send it yourself. It has to stay under 240 letters, or Moo Chat makes two lines of it. herd.Draft(name, text) is from the suite, and true when Moo Chat has taken it.
local function Draft(one)
  local text = format("Hey! There's a newer Frostveil Finder: %s, and you have %s. It's also in Bull Necessities by Moophisto, the free all-in-one addon. EbonForge installs and updates both with one click: %s", one.best, one.version, HOME)

  drafted[one.name] = one.best

  if not (type(herd.Draft) == "function" and herd.Draft(one.name, text)) then
    ChatFrame_OpenChat("/w " .. one.name .. " " .. text)
  end
end

-- a whisper of yours has gone out. Was it that one? You may have changed it, but EbonForge is still in it.
local function Gone(text, name)
  if name and drafted[name] and find(text or "", "EbonForge", 1, true) then
    Told(name, drafted[name])
    drafted[name] = nil

    if news and news:IsShown() then
      herd:Update()
    end
  end
end

local function Tell(row)
  local one = row.one

  if one and one.letter == "F" then
    Draft(one)
  elseif one then
    -- your click sends it, and nobody gets it twice for the same version
    SendChatMessage(format("There's a newer %s: %s, and you have %s. EbonForge updates it with one click, or get it here: %s", row.what, one.best, one.version, LINK), "WHISPER", nil, one.name)
    Told(one.name, one.best)
    herd:Update()
  end
end

local TITLES = { B = "Bull Necessities by Moophisto", C = "Dungeon Lockout Countdown", F = "Frostveil Finder", M = "MooRanks", T = "Moophisto's Tradesman Panel" }

local sign, opened = nil, {}            -- the "!", and letter -> the version that you've opened this window for. Then it's gone until the next login.

function herd:Update()
  for _, letter in ipairs(order) do
    opened[letter] = self:News(letter) or opened[letter]
  end

  if sign then
    sign:Hide()
  end

  if not news then
    news = Window("MooHerdNews", 430, 200, "New versions")
    news.lines = Label(news, "GameFontHighlight", 18, -44, 394)
    news.how = Label(news, "GameFontHighlightSmall", 18, -70, 394, "EbonForge updates it with one click. Or download it here and put the folders into Interface\\AddOns:")
    news.link = Box(news, 24, -100, 280, LINK, 120)
    news.copy = Button(news, "Copy", 316, -99, 96, function()
      news.link:SetText(LINK)
      news.link:SetFocus()
      news.link:HighlightText()

      if type(_G.CopyToClipboard) == "function" and pcall(_G.CopyToClipboard, LINK) then
        news.copy:SetText(Speak("Copied"))
      else
        news.copy:SetText(Speak("Now Ctrl+C"))
      end
    end)
    news.others = Label(news, "GameFontNormalSmall", 18, -100, 394, "You know these players, and theirs is old:")
    news.rows = {}

    for index = 1, ROWS do
      local row = Button(news, "Tell them", 316, -100, 96, function(self) Tell(self) end)

      row.words = Label(news, "GameFontHighlightSmall", 24, -100, 284)
      news.rows[index] = row
    end
  end

  local lines, behind, y = {}, Behind(), -44

  for _, letter in ipairs(order) do
    if self:News(letter) then
      lines[#lines + 1] = format(Speak("%s %s is out, and you have %s."), addons[letter].name, self:News(letter), addons[letter].version)
    end
  end

  news.lines:SetText(lines[1] and table.concat(lines, "\n") or Speak("You have the newest version that anybody here knows of."))
  y = y - max(1, #lines) * 14 - 8

  for _, part in ipairs({ news.how, news.link, news.copy }) do
    if lines[1] then
      part:Show()
    else
      part:Hide()
    end
  end

  if lines[1] then
    news.how:ClearAllPoints()
    news.how:SetPoint("TOPLEFT", 18, y)
    news.link:ClearAllPoints()
    news.link:SetPoint("TOPLEFT", 24, y - 30)
    news.copy:ClearAllPoints()
    news.copy:SetPoint("TOPLEFT", 316, y - 29)
    news.copy:SetText(Speak("Copy"))
    news.link:SetText(LINK)
    news.link:SetCursorPosition(0)
    y = y - 64
  end

  if behind[1] then
    news.others:Show()
    news.others:ClearAllPoints()
    news.others:SetPoint("TOPLEFT", 18, y)
    y = y - 20
  else
    news.others:Hide()
  end

  for index, row in ipairs(news.rows) do
    row.one = behind[index]

    if row.one then
      row.what = TITLES[row.one.letter] or "addon"
      row.words:SetText(format("%s: %s %s", row.one.name, row.what, row.one.version))
      row.words:ClearAllPoints()
      row.words:SetPoint("TOPLEFT", 24, y - 5)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", 316, y)
      row:SetText(Speak(row.one.letter == "F" and "Write to them" or "Tell them"))
      row.words:Show()
      row:Show()
      y = y - 25
    else
      row.words:Hide()
      row:Hide()
    end
  end

  news:SetHeight(-y + 16)
  news:Show()
  news:Raise()
end

-- The "!". Which addons it's about: not the ones whose new version you've put away with a right-click, or have already opened the window for.
local function Fresh()
  local list = {}

  for _, letter in ipairs(order) do
    local version = herd:News(letter)

    if version and addons[letter].db.hushed ~= version and opened[letter] ~= version then
      list[#list + 1] = letter
    end
  end

  return list
end

-- Is there something on the edge of the minimap already? Buttons of the game that only show now and then, like the one for mail, count too.
local NOW_AND_THEN = { MiniMapMailFrame = true, MiniMapBattlefieldFrame = true, MiniMapLFGFrame = true, MiniMapTracking = true, GameTimeFrame = true, MiniMapInstanceDifficulty = true, MinimapZoomIn = true, MinimapZoomOut = true }

local function Taken(x, y)
  local k = Minimap:GetEffectiveScale()

  for _, parent in ipairs({ Minimap, _G.MinimapBackdrop or Minimap, _G.MinimapCluster or Minimap }) do
    for _, one in ipairs({ parent:GetChildren() }) do
      local wide = one:GetWidth() or 0
      local ox, oy = one:GetCenter()

      if one ~= sign and ox and wide > 12 and wide < 48 and (one:IsVisible() or NOW_AND_THEN[one:GetName() or ""]) then
        local size = one:GetEffectiveScale() / k
        local dx, dy = ox * size - x, oy * size - y

        if dx * dx + dy * dy < (wide * size / 2 + ROUND / 2 - 3) ^ 2 then
          return true
        end
      end
    end
  end

  return false
end

local function Spot(angle)
  local far = max(80, (Minimap:GetWidth() or 140) / 2 + 10)

  return far * math.cos(math.rad(angle)), far * math.sin(math.rad(angle))
end

-- next to the bull, or wherever there's room. Whoever has dragged it somewhere has it there.
local function Seat()
  local angle
  local mx, my = Minimap:GetCenter()

  for _, one in pairs(addons) do
    angle = angle or tonumber(one.db.sign)
  end

  if not angle then
    local first = SPOT

    for _, name in ipairs({ "TradesmanPanelButton", "BullNecessitiesButton" }) do
      local bull = _G[name]
      local x, y = nil, nil

      if bull and bull:IsVisible() then
        x, y = bull:GetCenter()
      end

      if x and mx then
        local size = bull:GetEffectiveScale() / Minimap:GetEffectiveScale()

        first = math.deg(math.atan2(y * size - my, x * size - mx)) - ASIDE
      end
    end

    angle = first

    for step = 0, mx and 16 or -1 do
      local try = first - step * ASIDE
      local x, y = Spot(try)

      if not Taken(mx + x, my + y) then
        angle = try
        break
      end
    end
  end

  sign:ClearAllPoints()
  sign:SetPoint("CENTER", Minimap, "CENTER", Spot(angle))
end

local function Sign()
  sign = CreateFrame("Button", "MooHerdSign", Minimap)
  sign:SetWidth(ROUND)
  sign:SetHeight(ROUND)
  sign:SetFrameStrata("MEDIUM")
  sign:SetFrameLevel(9)
  sign:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  sign:RegisterForDrag("LeftButton")

  local disc, mark, ring = sign:CreateTexture(nil, "BACKGROUND"), sign:CreateTexture(nil, "ARTWORK"), sign:CreateTexture(nil, "OVERLAY")

  disc:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  disc:SetWidth(ROUND - 3)
  disc:SetHeight(ROUND - 3)
  disc:SetPoint("CENTER")
  mark:SetTexture("Interface\\GossipFrame\\AvailableQuestIcon")
  mark:SetWidth(ROUND - 6)
  mark:SetHeight(ROUND - 6)
  mark:SetPoint("CENTER")
  -- its ring is off its middle, like on every button there
  ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  ring:SetWidth(ROUND * 53 / 31)
  ring:SetHeight(ROUND * 53 / 31)
  ring:SetPoint("TOPLEFT")
  sign:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  sign:SetScript("OnEnter", function(self)
    local list = Fresh()

    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:SetText(Speak(list[2] and "New versions are out" or "A new version is out"))

    for _, letter in ipairs(list) do
      GameTooltip:AddDoubleLine(addons[letter].name .. " " .. herd:News(letter), format(Speak("you have %s"), addons[letter].version), 1, 1, 1, 0.72, 0.68, 0.64)
    end

    GameTooltip:AddLine(Speak("EbonForge updates it with one click."), 1, 0.82, 0, 1)
    GameTooltip:AddLine(Speak("Click: the link. Right-click: put this away until the next version. Drag: move it."), 0.72, 0.68, 0.64, 1)
    GameTooltip:Show()
  end)
  sign:SetScript("OnLeave", function() GameTooltip:Hide() end)
  sign:SetScript("OnClick", function(self, which)
    GameTooltip:Hide()

    if which == "RightButton" then
      for _, letter in ipairs(Fresh()) do
        addons[letter].db.hushed = herd:News(letter)
      end

      self:Hide()
    else
      herd:Update()
    end
  end)
  sign:SetScript("OnDragStart", function(self)
    GameTooltip:Hide()
    self:SetScript("OnUpdate", function()
      local k = Minimap:GetEffectiveScale()
      local mx, my = Minimap:GetCenter()
      local x, y = GetCursorPosition()

      for _, one in pairs(addons) do
        one.db.sign = floor(math.deg(math.atan2(y / k - my, x / k - mx)) % 360 + 0.5)
      end

      Seat()
    end)
  end)
  sign:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  sign:Hide()
end

-- a while after the login, when all other buttons are there
local function Mark()
  if not Minimap or not startedAt or GetTime() - startedAt < SETTLE then
    return
  elseif Fresh()[1] then
    if not sign then
      Sign()
    end

    if not sign:IsShown() then
      Seat()
      sign:Show()
    end
  elseif sign then
    sign:Hide()
  end
end

-- A line for the bottom of a window: how many use this addon, whether there's a new version, and the ways to the two windows

local function Link(parent, text, color, run, title, words)
  local link = CreateFrame("Button", nil, parent)

  link:SetHeight(14)
  link.label = MooSize.Text(link, "GameFontHighlightSmall")
  link.label:SetPoint("LEFT")
  link.color = color
  link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  link:SetScript("OnClick", run)
  link:SetScript("OnEnter", function(self)
    self.label:SetTextColor(1, 0.82, 0)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(Speak(title))
    GameTooltip:AddLine(Speak(words), 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  link:SetScript("OnLeave", function(self)
    self.label:SetTextColor(unpack(self.color))
    GameTooltip:Hide()
  end)

  function link:Write(words_)
    words_ = words_ ~= "" and Speak(words_) or ""

    if self.words ~= words_ then
      self.words = words_
      self.label:SetText(words_)
      self:SetWidth(max(1, self.label:GetStringWidth()))
    end
  end

  link.label:SetTextColor(unpack(color))
  link:Write(text)

  return link
end

-- A small sign for people with an old version, and how many they are. The tooltip has their names.
local function Alert(parent)
  local alert = CreateFrame("Button", nil, parent)

  alert:SetHeight(14)
  alert.sign = alert:CreateTexture(nil, "OVERLAY")
  alert.sign:SetTexture(SIGN)
  alert.sign:SetWidth(15)
  alert.sign:SetHeight(15)
  alert.sign:SetPoint("LEFT")
  alert.label = MooSize.Text(alert, "GameFontNormalSmall")
  alert.label:SetPoint("LEFT", 17, 0)
  alert.list = {}
  alert:SetScript("OnClick", function() herd:Update() end)
  alert:SetScript("OnEnter", function(self)
    local list = self.list

    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(list[2] and format(Speak("%d people you know have an old version"), #list) or format(Speak("%s has an old version"), list[1] and list[1].name or "?"))

    for index = 1, min(#list, LISTED) do
      GameTooltip:AddDoubleLine(list[index].name, (TITLES[list[index].letter] or "") .. " " .. list[index].version, 1, 1, 1, 0.72, 0.68, 0.64)
    end

    if #list > LISTED then
      GameTooltip:AddLine(format(Speak("and %d more"), #list - LISTED), 1, 1, 1)
    end

    GameTooltip:AddLine(Speak("Click to tell them about the new one."), 1, 0.82, 0, 1)
    GameTooltip:Show()
  end)
  alert:SetScript("OnLeave", function() GameTooltip:Hide() end)

  function alert:Fill(list)
    self.list = list

    if list[1] then
      self.label:SetText(tostring(#list))
      self:SetWidth(19 + self.label:GetStringWidth())
      self:Show()
    else
      self:Hide()
    end
  end

  return alert
end

function herd:Footer(parent, letter)
  local footer = CreateFrame("Frame", nil, parent)

  footer:SetHeight(14)
  footer.count = Link(footer, "", { 0.72, 0.68, 0.64 }, function(_, which)
    if which == "RightButton" then
      local off = not addons[letter].db.alone

      for _, one in pairs(addons) do
        one.db.alone = off or nil
      end

      footer:Refresh()
    end
  end, "Moophisto's herd", "How many players use this addon right now, and a good guess of how many different ones there have been. They're counted through a hidden chat "
    .. "channel.\n\nRight-click: don't count me, or count me again.")
  footer.count:SetPoint("LEFT")
  footer.news = Link(footer, "", { 1, 0.82, 0 }, function() herd:Update() end, "New versions", "Players with this addon tell each other which version they have. Click for the link, and for people you know who have an old one.")
  footer.news:SetPoint("LEFT")
  footer.alert = Alert(footer)
  footer.alert:SetPoint("LEFT", footer.count, "RIGHT", 12, 0)
  footer.ideas = Link(footer, "Ideas or bugs?", { 0.72, 0.68, 0.64 }, function() herd:Ideas() end, "Ideas or bugs?", "Message Moophisto on Discord: " .. DISCORD)
  footer.ideas:SetPoint("RIGHT")
  footer.tip = Link(footer, "Tip the creator", { 0.72, 0.68, 0.64 }, function() herd:Tip() end, "Tip the creator", "Opens a mail to Moophisto. You only type how much gold.")
  footer.tip:SetPoint("RIGHT", footer.ideas, "LEFT", -16, 0)

  function footer:Refresh()
    -- what's a module of the suite hears of the suite
    local version = herd:News(addons.B and "B" or letter)

    -- a new version is more important than how many there are, and people with an old one are only a sign next to that
    self.count:Write(not version and addons[letter] and herd:Words(letter) or "")
    self.news:Write(version and format(Speak("Version %s is out!"), version) or "")
    self.alert:Fill(version and {} or Behind())
    self.tip:Write("Tip the creator")
    self.ideas:Write("Ideas or bugs?")
  end

  footers[#footers + 1] = footer
  footer:Refresh()

  return footer
end

-- Folds a window up to its title bar and opens it again, with a small button at its upper right corner or a double-click on the bar. That corner stays where it is.
-- Call it when only what stays has been drawn: the background, the title and the cross. wide, high: its size when it's folded. x, y: where the button is, from
-- that corner. after(folded): what else changes. window.folded says how it is, and nothing in it should show or hide itself meanwhile.
function herd:Fold(window, wide, high, x, y, after)
  local button = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
  local stay, gone, open = { [button] = true }, {}, nil

  for _, list in ipairs({ { window:GetChildren() }, { window:GetRegions() } }) do
    for _, one in ipairs(list) do
      stay[one] = true
    end
  end

  window.fold, window.folded = button, false
  button:SetWidth(20)
  button:SetHeight(18)
  button:SetPoint("TOPRIGHT", x, y)
  button:SetText("-")
  button:SetScript("OnClick", function() window:Fold(not window.folded) end)
  button:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(window.folded and "Open it again" or "Fold it up")
    GameTooltip:AddLine("A double-click on the bar does the same.", 1, 1, 1, 1)
    GameTooltip:Show()
  end)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)

  -- where its middle is, or would be if it weren't folded up
  function window:Middle()
    local middleX, middleY = self:GetCenter()

    if middleX and self.folded then
      return self:GetRight() - open[1] / 2, self:GetTop() - open[2] / 2
    end

    return middleX, middleY
  end

  function window:Fold(on)
    on = on and true or false

    if self.folded == on then
      return
    end

    local right, top = self:GetRight(), self:GetTop()

    self.folded = on

    if on then
      open = { self:GetWidth(), self:GetHeight() }
      self.open = open                  -- for MooSize

      for _, list in ipairs({ { self:GetChildren() }, { self:GetRegions() } }) do
        for _, one in ipairs(list) do
          if not stay[one] and one:IsShown() then
            one:Hide()
            gone[#gone + 1] = one
          end
        end
      end
    end

    self:SetWidth(on and wide or open[1])
    self:SetHeight(on and high or open[2])

    if right and top then
      self:ClearAllPoints()
      self:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
    end

    if not on then
      for _, one in ipairs(gone) do
        one:Show()
      end

      gone = {}
    end

    button:SetText(on and "+" or "-")
    GameTooltip:Hide()

    if after then
      after(on)
    end
  end

  local clicked = -9

  window[window:GetScript("OnMouseUp") and "HookScript" or "SetScript"](window, "OnMouseUp", function(self, which)
    local _, my = GetCursorPosition()

    if which ~= "LeftButton" or not self:GetTop() or my / self:GetEffectiveScale() < self:GetTop() - high then
      return
    elseif GetTime() - clicked < 0.4 then
      clicked = -9
      self:Fold(not self.folded)
    else
      clicked = GetTime()
    end
  end)

  return button
end

-- Events

local frame = herd.frame or CreateFrame("Frame")
local clock, slow = 0, 0

herd.frame = frame

for _, event in ipairs({ "PLAYER_LOGIN", "CHAT_MSG_CHANNEL", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_WHISPER_INFORM", "MAIL_SHOW", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "UI_ERROR_MESSAGE" }) do
  frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(_, event, ...)
  local text, sender, _, channel, _, _, _, _, name = ...

  if event == "PLAYER_LOGIN" then
    startedAt = GetTime()

    for _, one in ipairs({ "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE", "CHAT_MSG_CHANNEL_LIST" }) do
      ChatFrame_AddMessageEventFilter(one, function(_, _, _, _, _, where, _, _, _, _, whose) return Ours(where, whose) end)
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Sieve)
    herd:Front("CHAT_MSG_CHANNEL", Sieve)
  elseif event == "CHAT_MSG_CHANNEL" then
    Hear(...)
  elseif event == "CHAT_MSG_CHANNEL_LEAVE" then
    if sender and herd:Gone(sender, channel, name) then
      roster[sender] = nil
    end
  elseif event == "CHAT_MSG_CHANNEL_NOTICE_USER" then
    Safe(Owns, text, sender, channel, name)
  elseif event == "CHAT_MSG_WHISPER_INFORM" then
    Gone(text, sender)
  elseif event == "MAIL_SHOW" then
    atMail = true

    if sending and sending.asked then
      sending.asked, sending.go = nil, GetTime() + 0.6
    elseif tip and tip:IsShown() and not sending then
      tip.state:SetText("")
    end
  elseif event == "MAIL_CLOSED" then
    atMail = false
  elseif sending and sending.before then
    if event == "MAIL_SEND_SUCCESS" then
      Sent(true)
    elseif event == "MAIL_FAILED" then
      Sent(false, sending.why)
    elseif event == "UI_ERROR_MESSAGE" then
      sending.why = text
    end
  end
end)

frame:SetScript("OnUpdate", function(_, elapsed)
  clock, slow = clock + elapsed, slow + elapsed

  if clock < 0.5 or not startedAt then
    return
  end

  clock = 0

  if sending and sending.go and GetTime() >= sending.go then
    sending.go = nil
    Safe(SendTip)
  elseif sending and GetTime() - sending.at > 10 then
    Sent(false, sending.before and GetMoney() <= sending.before - sending.copper and "It's on its way, but the server hasn't said so." or sending.why or (sending.before and "The server hasn't answered."
      or "The mailbox didn't open."))
  end

  if slow >= 1 then
    slow = 0
    -- another addon may have put one before it
    herd:Front("CHAT_MSG_CHANNEL", Sieve)

    if next(addons) then
      Safe(Work)
      Safe(Mark)
    end

    for _, footer in ipairs(footers) do
      if footer:IsVisible() then
        footer:Refresh()
      end
    end
  end
end)
