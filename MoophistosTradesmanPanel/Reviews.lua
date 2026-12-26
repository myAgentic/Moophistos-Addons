-- Reviews on the DP market. After an order both can say how it went, in one of a few fixed sentences, and everybody with this panel can
-- see it. There's no room for words of your own: the rules of the server don't want players to stir up trouble about each other, a
-- ticket is the place for that. They are about a player, not about a character: what somebody has done counts for all of their characters, see
-- Kin.lua.
--
-- They travel through the hidden channel, see Channel.lua, and there the server says who is talking:
--   rate;<player>;<what>;<days ago>;?                       the author himself
--   about;<player>,<player>,...;?                           what do you know about these?
--   told;<player>;<author>=<what>-<days ago>,...;?          what somebody has heard from the authors themselves
--   deny;<author>,<author>,...;?                            the reviewed player says that these aren't true
--   nope;<character>;<author>,<author>,...;?                the same about another character of theirs
-- What isn't from the author himself only counts when at least two others tell the same. Names can have an s in them, so all of these
-- lines go out in a way that somebody who is drunk can say.

local _, TP = ...

local floor, max, min, random = math.floor, math.max, math.min, math.random
local format, gmatch, match = string.format, string.gmatch, string.match

local Channel = TP.Channel
local OLD = 180                         -- days that a review is kept
local MOST = 500                        -- players whose reviews are kept
local EACH = 60                         -- reviews of one player
local NAMES = 14                        -- players in one question
local ASK = 900                         -- seconds until the same player is asked about again
local LINE = 200                        -- bytes in one answer
local ENOUGH = 3                        -- when that many others have told it, you don't have to
local AUTHOR = 40                       -- players that one author can review until you log out

-- The sentences: number -> { text, good, who it's about: "sell", "buy" or both }
TP.VERDICTS = {
  [1] = { "Everything as agreed", true },
  [2] = { "Fast and friendly", true },
  [5] = { "Backed out after we had agreed", false },
  [6] = { "Didn't hand over the items", false, "sell" },
  [7] = { "Didn't pay", false, "buy" },
  [8] = { "Wanted another price afterwards", false },
  [9] = { "Never showed up", false },
}

local askedAt = {}                      -- name -> when you've asked about them
local saidAt = {}                       -- name -> when your own review about them was said
local toldAt = {}                       -- name -> { teller -> when they have told something about them }
local pending = {}                      -- names that an answer is due for
local authors = {}                      -- author -> how many players they have reviewed since you're here
local lastAsk, deniedAt = -10, -120

-- all of them: player -> author -> { what, day, first, tellers, no }. first: heard from the author. no: the player says it isn't true
local function All()
  return TP.realm.reviews
end

local function Today()
  return floor(time() / 86400)
end

local function Of(name, make)
  local all = All()

  if not all[name] and make then
    local count, oldest = 0, nil

    for known, list in pairs(all) do
      count = count + 1

      if not oldest or (list.at or 0) < (all[oldest].at or 0) then
        oldest = known
      end
    end

    if count >= MOST then
      all[oldest] = nil
    end

    all[name] = { list = {}, at = time() }
  end

  return all[name]
end

local function Size(list)
  local count = 0

  for _ in pairs(list) do
    count = count + 1
  end

  return count
end

-- is this one of your own characters?
local function IsMine(name)
  return TP.realm.people[name] ~= nil
end

-- does a review count? One from hearsay needs two who tell it.
local function Counts(review)
  return review.first or review.tellers and Size(review.tellers) >= 2 or false
end

-- the reviews of one character, added to a list. sure: it belongs to the player that this is about, without a doubt
local function Collect(name, sure, list)
  for author, review in pairs(Of(name) and Of(name).list or {}) do
    local verdict = TP.VERDICTS[review.what]

    if verdict and Today() - review.day <= OLD then
      -- a player who says that a character is theirs also has its bad name, but a good one can't be borrowed
      list[#list + 1] = { author = author, what = review.what, text = verdict[1], good = verdict[2], day = review.day, counts = Counts(review)
        and (sure or not verdict[2]), first = review.first, no = review.no, about = name, sure = sure }
    end
  end
end

-- What is known about a player, whichever of their characters it was: how many good and bad ones, how many bad ones they say aren't true, all of
-- them, the newest first, and the other characters: { name, sure }. A player who has reviewed several of them counts once, with the newest
-- one, and nobody can review himself.
function TP.Reviews(name)
  local good, bad, denied, all, list, others, counted = 0, 0, 0, {}, {}, {}, {}
  local kin = TP.Kin(name)

  Collect(name, true, all)

  for other, sure in pairs(kin) do
    others[#others + 1] = { name = other, sure = sure }
    Collect(other, sure, all)
  end

  table.sort(others, function(a, b) return a.name < b.name end)
  table.sort(all, function(a, b)
    if a.day ~= b.day then
      return a.day > b.day
    elseif a.author ~= b.author then
      return a.author < b.author
    end

    return a.about < b.about
  end)

  for _, one in ipairs(all) do
    if one.author ~= name and kin[one.author] == nil then
      local who = one.counts and TP.Account(one.author)

      list[#list + 1] = one

      if who and counted[who] then
        one.counts, one.older = false, true
      elseif who then
        counted[who] = true
        good = good + (one.good and 1 or 0)
        denied = denied + (not one.good and one.no and 1 or 0)
        bad = bad + (not one.good and not one.no and 1 or 0)
      end
    end
  end

  return good, bad, denied, list, others
end

local function Keep(name, author, what, day, teller)
  if not TP.VERDICTS[what] or name == author or #name > 40 or #author > 40 then
    return
  end

  local of = Of(name, true)
  local review = of.list[author]

  -- what the author says is right. What others tell can't change that, only add to what isn't sure.
  if not teller then
    of.list[author] = { what = what, day = day, first = true, no = review and review.what == what and review.no or nil }
  elseif review and review.first then
    return
  elseif review and review.what == what then
    review.tellers = review.tellers or {}

    if Size(review.tellers) < 5 then
      review.tellers[teller] = true
    end
  elseif not review and Size(of.list) < EACH then
    of.list[author] = { what = what, day = day, tellers = { [teller] = true } }
  end

  of.at = time()
  TP.Changed()
end

-- Yours

local function Say(name)
  Channel.Say(function()
    local review = Of(name) and Of(name).list[TP.name]

    if review then
      saidAt[name] = GetTime()

      return format("rate;%s;%d;%d;?", Channel.Sober(name), review.what, max(0, Today() - review.day))
    end
  end)
end

-- the sentences that fit to an order: what the other one did was selling or buying
function TP.VerdictsFor(order)
  local list, theirs = {}, order.role == "buy" and "sell" or "buy"

  for what = 1, 9 do
    local verdict = TP.VERDICTS[what]

    if verdict and (not verdict[3] or verdict[3] == theirs) then
      list[#list + 1] = what
    end
  end

  return list
end

-- An order can be reviewed when it's over, or when a day after the yes it still isn't.
function TP.MayRate(order)
  return order.deal and (order.over or time() - order.deal > 86400) and true or false
end

function TP.Rate(order, what)
  if not TP.MayRate(order) then
    return false, "You can review an order when it's over, or a day after you've agreed on it."
  end

  order.review = what
  Keep(order.with, TP.name, what, Today())
  Channel.Want()
  Say(order.with)

  return true
end

-- the reviews about you that aren't true, whichever of your characters they are about
local function SayDenied()
  deniedAt = GetTime()

  for name in pairs(TP.realm.people) do
    Channel.Say(function()
      local list, long = {}, 0

      for author, review in pairs(Of(name) and Of(name).list or {}) do
        if review.no and long + #author < LINE - #name then
          list[#list + 1] = author
          long = long + #author + 1
        end
      end

      return #list > 0 and format(name == TP.name and "deny;%s%s;?" or "nope;%s;%s;?", name == TP.name and "" or Channel.Sober(name),
        Channel.Sober(table.concat(list, ","))) or nil
    end)
  end
end

-- one of them isn't true. about: which character of yours it is about
function TP.Deny(author, about)
  local of = Of(about or TP.name)
  local review = of and TP.realm.people[about or TP.name] and of.list[author]

  if review and not review.no then
    review.no = true
    Channel.Want()
    SayDenied()
    TP.Changed()
  end
end

-- Asking: the names that are on the page right now, and their other characters. They go out together, and nobody is asked about twice in a quarter
-- of an hour.
function TP.AskReviews(names)
  if Channel.State() ~= "in" and Channel.State() ~= "asked" or GetTime() - lastAsk < 6 then
    return
  end

  local list = {}

  local function Add(name)
    if #list < NAMES and not IsMine(name) and (not askedAt[name] or GetTime() - askedAt[name] > ASK) then
      list[#list + 1] = name
      askedAt[name] = GetTime()
    end
  end

  for _, name in ipairs(names) do
    Add(name)
  end

  for _, name in ipairs(names) do
    for other in pairs(IsMine(name) and {} or TP.Kin(name)) do
      Add(other)
    end
  end

  if #list > 0 then
    lastAsk = GetTime()
    Channel.Say(format("about;%s;?", Channel.Sober(table.concat(list, ","))))
  end
end

-- how many others have told something about this player just now
local function Tellers(name)
  local count = 0

  for _, at in pairs(toldAt[name] or {}) do
    count = count + (GetTime() - at < 120 and 1 or 0)
  end

  return count
end

-- What you have heard from the authors themselves goes on to those who ask.
local function Tell(name)
  pending[name] = nil

  if Tellers(name) >= ENOUGH then
    return
  end

  Channel.Say(function()
    local list, long, all = {}, 0, {}

    Collect(name, true, all)
    table.sort(all, function(a, b) return a.day > b.day or a.day == b.day and a.author < b.author end)

    for _, review in ipairs(all) do
      local text = review.first and not IsMine(review.author) and format("%s=%d-%d", review.author, review.what,
        max(0, Today() - review.day))

      if text and long + #text < LINE - #name then
        list[#list + 1] = text
        long = long + #text + 1
      end
    end

    return #list > 0 and format("told;%s;%s;?", Channel.Sober(name), Channel.Sober(table.concat(list, ","))) or nil
  end)
end

-- What others say

Channel.On("rate", function(rest, sender)
  local name, what, days = match(Channel.Unsober(rest), "^([^;,=]+);(%d);(%d+);%?")

  if name and not (Of(name) and Of(name).list[sender]) then
    authors[sender] = (authors[sender] or 0) + 1
  end

  if name and (authors[sender] or 0) <= AUTHOR then
    Keep(name, sender, tonumber(what), Today() - min(tonumber(days), OLD))

    -- a review about you from somebody you've never had an order with
    if name == TP.name then
      local met = false

      for _, order in pairs(TP.me.orders) do
        met = met or order.with == sender and order.deal ~= nil
      end

      if not met and not TP.VERDICTS[tonumber(what)][2] then
        TP.Deny(sender)
      end
    end
  end
end)

Channel.On("about", function(rest)
  local list, count = match(Channel.Unsober(rest), "^([^;=]+);%?"), 0

  for name in gmatch(list or "", "[^,]+") do
    count = count + 1
    askedAt[name] = GetTime()           -- the answers are for everybody, so you don't have to ask as well

    if count > NAMES + 2 then
      return
    end

    TP.KinAsked(name)

    if name == TP.name and GetTime() - deniedAt >= 120 then
      SayDenied()
    elseif name ~= TP.name and Of(name) then
      local own = Of(name).list[TP.name]

      if own and GetTime() - (saidAt[name] or -120) >= 120 then
        saidAt[name] = GetTime()
        TP.After(1 + 5 * random(), function() Say(name) end)
      end

      if not pending[name] then
        for author, review in pairs(Of(name).list) do
          if review.first and not IsMine(author) then
            pending[name] = true
            TP.After(5 + 12 * random(), function() Tell(name) end)
            break
          end
        end
      end
    end
  end
end)

Channel.On("told", function(rest, sender)
  local name, list = match(Channel.Unsober(rest), "^([^;,=]+);([^;]+);%?")

  -- nobody is asked to praise himself
  if not name or name == sender then
    return
  end

  toldAt[name] = toldAt[name] or {}
  toldAt[name][sender] = GetTime()

  for author, what, days in gmatch(list, "([^,=]+)=(%d)%-(%d+)") do
    if author ~= sender and author ~= TP.name then
      Keep(name, author, tonumber(what), Today() - min(tonumber(days), OLD), sender)
    end
  end
end)

-- these authors haven't told the truth about this character, it says
local function NotTrue(name, list)
  local of = Of(name)

  for author in gmatch(of and list or "", "[^,]+") do
    if of.list[author] then
      of.list[author].no = true
      TP.Changed()
    end
  end
end

Channel.On("deny", function(rest, sender)
  NotTrue(sender, match(Channel.Unsober(rest), "^([^;=]+);%?"))
end)

Channel.On("nope", function(rest, sender)
  local name, list = match(Channel.Unsober(rest), "^([^;,=]+);([^;=]+);%?")

  -- only for a character that is theirs without a doubt
  if name and TP.Kin(sender)[name] then
    NotTrue(name, list)
  end
end)

TP.OnStart(function()
  for name, of in pairs(All()) do
    if type(name) ~= "string" or type(of) ~= "table" or type(of.list) ~= "table" then
      All()[name] = nil
    else
      for author, review in pairs(of.list) do
        if type(author) ~= "string" or type(review) ~= "table" or not TP.VERDICTS[review.what] or type(review.day) ~= "number"
          or Today() - review.day > OLD then
          of.list[author] = nil
        end
      end

      if next(of.list) == nil then
        All()[name] = nil
      end
    end
  end
end)
