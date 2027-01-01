-- The services list: players offer runs, Torment unlocks, crafting and other things for gold or for things from Ebonhold's shop, and everybody with this panel sees it.
--
-- The posts travel through the hidden channel, see Channel.lua:
--   offer;<1-3>;<category>;<gold>;<1: a slot, 0: in all>;<minutes since it was posted>;<text>;?p<DP>
--   gone;<1-3>;?               taken off the list
-- Runs have more, after the ?: ;r<h: hosts it, w: wants it>,<free slots>,<Torment>,<d, h or t: what that one plays>,<minute at which it starts, in the time of the whole world>
-- with a - for what isn't said. Older versions stop reading at the ?, so for them a request begins with WTB. Joining a run is in Runs.lua.
-- The p only stands there when it's about things from the shop, and it says that this was said in the world chat with its exact price, see Public.lua. The number after it: it's paid with
-- things from the shop that cost so many DP.
-- Every player has three places, and everybody else only listens to those three, so nobody can fill the list. The three are for all of your characters together: the one
-- that you play says them, and a post can also be for one character alone.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, gsub, lower, match, sub = string.format, string.gsub, string.lower, string.match, string.sub

local Channel = TP.Channel
local PLACES = 3                        -- posts that a player can have
local LETTERS, BYTES = 70, 210          -- how long the text of a post can be. A line in the chat ends after 240 bytes, see Shout.lua.
local MOST = 214748                     -- gold that a character can carry
local LIST = 400                        -- posts that are kept, far more than anybody reads
local RETURN = 3 * 86400                -- seconds after a logout in which your posts come back by themselves
local MOST_DP = 99999
local RUNBYTES = 180                    -- the text of a run is a bit shorter in other alphabets, because its line has more in it
local OVER = 3600                       -- seconds after its start in which a run is still on the list
TP.RUNS = 4                             -- the first so many categories are runs, with slots, a start and so on
TP.RUN_SLOTS, TP.RUN_TIER, TP.RUN_AHEAD = 39, 99, 4320
local IN_ITEMS = " (for shop items worth %d DP)"  -- older versions only know gold, so the text says it to them, too

TP.SERVICES = {
  { "Torment", "Spell_Shadow_SoulLeech_3" },
  { "Raids", "INV_Misc_Head_Dragon_01" },
  { "Dungeons", "INV_Misc_Key_04" },
  { "Leveling", "Spell_Holy_WordFortitude" },
  { "Crafting", "Trade_BlackSmithing" },
  { "Other", "INV_Misc_Note_01" },
}
TP.POST_PLACES, TP.POST_LETTERS = PLACES, LETTERS

-- of others, by "name/place": { who, place, category, gold, dp, each, since, heard, text, public, away = since when he's offline }
local posts = {}
local hidden = {}                       -- players whose posts you don't want to see, until you log out

-- one line without anything that the game or this list reads as a sign of its own
local function Clean(text)
  text = strtrim((gsub(gsub(tostring(text or ""), "[%c|;^~]", " "), "%s+", " ")))

  local letters = 0

  -- some letters are more than one byte, and only the first of those begins one
  for at in string.gmatch(text, "()[^\128-\191]") do
    letters = letters + 1

    if letters > LETTERS or at > BYTES then
      return strtrim(sub(text, 1, at - 1))
    end
  end

  return text
end

-- A run: { look = somebody wants one and doesn't offer it, left = free slots, tier = Torment, role, start = minutes, in the time of the whole world }. Gives back what makes sense of it, or nil.
function TP.CleanRun(run, category)
  if type(run) ~= "table" then
    return nil
  end

  local function Whole(value, least, most)
    value = tonumber(value)

    return value and value >= least and value <= most and floor(value) or nil
  end

  local isRun = (TP.SERVICES[category] and category or #TP.SERVICES) <= TP.RUNS
  local clean = { look = run.look and true or nil }

  if isRun then
    clean.left = not clean.look and Whole(run.left, 0, TP.RUN_SLOTS) or nil
    clean.tier = Whole(run.tier, 1, TP.RUN_TIER)
    clean.role = clean.look and (run.role == "d" or run.role == "h" or run.role == "t") and run.role or nil
    clean.start = Whole(run.start, 1, 99999999)
  end

  return next(clean) and clean or nil
end

-- it has begun so long ago that nobody can join it any more
function TP.RunOver(run)
  return run ~= nil and run.start ~= nil and run.start * 60 + OVER < time()
end

local function WriteRun(run)
  return run and format(";r%s,%s,%s,%s,%s", run.look and "w" or "h", run.left or "-", run.tier or "-", run.role or "-", run.start or "-") or ""
end

local function ReadRun(text, category)
  local way, left, tier, role, start = match(text, "^;r([hw]),([%d%-]+),([%d%-]+),([dht%-]),([%d%-]+)")

  return way and TP.CleanRun({ look = way == "w", left = left, tier = tier, role = role, start = start }, category) or nil
end

function TP.PostPrice(post)
  return post.dp and format("%s DP%s", TP.Number(post.dp), post.each and " a slot" or "") or post.gold == 0 and "Ask" or format("%s|cffffd700g|r%s", TP.Number(post.gold), post.each and " a slot" or "")
end

-- Your own posts: place -> { category, gold, dp, each, text, since, on, only, said }. on: it's on the list, otherwise it only waits here. only: the one character that offers it, or nil
-- for all of yours. said: what the world chat has heard about it.

local function Mine()
  return TP.realm.market.services
end

TP.MyPosts = Mine

local function Count()
  local count = 0

  for _ in pairs(posts) do
    count = count + 1
  end

  return count
end

Channel.Keeps(posts)

for place = 1, PLACES do
  Channel.Post("offer" .. place, function()
    local post = Mine()[place]

    if not TP.Offered(post) then
      return nil
    end

    local items = post.dp and format(IN_ITEMS, post.dp) or ""

    return format("offer;%d;%d;%d;%d;%d;%s;?%s%s", place, post.category, post.gold, post.each and 1 or 0, max(0, floor((time() - post.since) / 60)),
      Channel.Sober((post.run and post.run.look and "WTB " or "") .. post.text .. (#post.text + #items <= (post.run and RUNBYTES or BYTES) and items or "")), TP.AboutShop(post) and "p" .. (post.dp or "") or "", WriteRun(post.run))
  end)
end

-- it's on the list with this character now, or it isn't any more
local function Say(place)
  if TP.Offered(Mine()[place]) then
    Channel.Want()
    Channel.Soon("offer" .. place)
  else
    Channel.Stop("offer" .. place, format("gone;%d;?", place))
  end
end

-- Puts a post on the list, a new one or in the place of an old one. only: the one character that offers it. dp: it's paid with things from the shop that cost so many DP, instead of
-- gold. run: see TP.CleanRun. Returns true and its place, or false and why not.
function TP.PutPost(place, category, gold, each, text, only, dp, run)
  text, run = Clean(text), TP.CleanRun(run, category)

  if run and run.look then
    text = strtrim((gsub(text, "^[wW][tT][bB]%A+", "")))
  end

  gold, dp = floor(tonumber(gold) or 0), floor(tonumber(dp) or 0)

  local post = { category = TP.SERVICES[category] and category or #TP.SERVICES, gold = dp > 0 and 0 or gold, dp = dp > 0 and dp or nil, each = each and true or false, text = text, since = time(),
    on = true, only = only, run = run }

  if #text < 4 then
    return false, run and run.look and "Say what you're looking for, for example: Naxxramas, full clear." or "Say what you offer, for example: Torment 10 unlock."
  elseif run and #text > RUNBYTES then
    return false, "That text is too long for a run. Make it a bit shorter."
  elseif run and run.look and TP.AboutShop(post) then
    return false, "A request goes by gold here. For things from Ebonhold's shop there's the DP market."
  elseif run and TP.RunOver(run) then
    return false, "That start is long over. Put in a new one."
  elseif gold > MOST then
    return false, format("Nobody can carry more than %s gold.", TP.Number(MOST))
  elseif dp > MOST_DP then
    return false, format("%s DP is the most for one service.", TP.Number(MOST_DP))
  elseif TP.AboutShop(post) and not TP.IsExact(post) then
    return false, "That's about things from Ebonhold's shop, and for those the rules want an exact price. Put in how many DP or how much gold you want."
  end

  for number = 1, PLACES do
    place = place or not Mine()[number] and number or nil
  end

  if not place then
    return false, format("You have %d posts already, that's the most. Delete one first.", PLACES)
  end

  if not Mine()[place] then
    TP.ForgetRiders(place)
  end

  post.said = Mine()[place] and Mine()[place].said
  Mine()[place] = post
  Say(place)
  TP.Changed()

  return true, place
end

-- takes one off the list, or puts it up again
function TP.SwitchPost(place, on)
  local post = Mine()[place]

  if not post or post.on == on then
    return
  end

  post.on = on

  if on then
    -- whoever puts it up with another character wants it there, too
    post.since, post.only = time(), post.only and TP.name or nil

    if TP.RunOver(post.run) then
      post.run.start = nil
      post.run = TP.CleanRun(post.run, post.category)
    end
  end

  Say(place)
  TP.Changed()
end

-- how many slots of a run of yours are free now
function TP.SetLeft(place, left)
  local post = Mine()[place]

  if post and post.run and post.run.left then
    post.run.left = max(0, min(TP.RUN_SLOTS, left))
    Say(place)
    TP.Changed()
  end
end

function TP.DropPost(place)
  TP.SwitchPost(place, false)
  Mine()[place] = nil
  TP.Changed()
end

function TP.HidePlayer(name)
  hidden[name] = true
  TP.Changed()
end

function TP.IsHidden(name)
  return hidden[name] or false
end

-- The list: yours first, then the newest. category: only those, "mine": only yours, nil: all. words: that are in the text or the name. way: "offer" or "want" for only those.
function TP.Posts(category, words, way)
  local list = {}

  local function Add(post)
    local look = post.run and post.run.look or false

    if (not way or look == (way == "want")) and (not category or category == "mine" and post.mine or category == post.category) and (TP.HasWord(post.text, words)
      or TP.HasWord(post.who, words)) then
      list[#list + 1] = post
    end
  end

  for place, post in pairs(Mine()) do
    -- one that isn't on the list only shows among your own
    if TP.Offered(post) or category == "mine" then
      Add({ who = TP.name, place = place, category = post.category, gold = post.gold, dp = post.dp, each = post.each, since = post.since,
        text = post.text, on = post.on, only = post.only, said = post.said, run = post.run, mine = true })
    end
  end

  for _, post in pairs(posts) do
    if not hidden[post.who] and (not post.away or TP.opt.offline) and not TP.RunOver(post.run) then
      Add(post)
    end
  end

  table.sort(list, function(a, b)
    if (a.mine or false) ~= (b.mine or false) then
      return a.mine or false
    elseif a.mine then
      return a.place < b.place
    elseif (a.away or 0) ~= (b.away or 0) then
      return TP.Sooner(a, b)
    elseif a.since ~= b.since then
      return a.since > b.since
    elseif a.who ~= b.who then
      return a.who < b.who
    end

    return a.place < b.place
  end)

  return list
end

-- What others say

Channel.On("offer", function(rest, sender)
  local place, category, gold, each, minutes, text, more, tail = match(rest, "^([1-9]);(%d+);(%d+);([01]);(%d+);([^;]*);%?(%w*)(.*)$")
  local dp = tonumber(match(more or "", "^p(%d+)"))

  place, category, gold, minutes = tonumber(place), tonumber(category), tonumber(gold), tonumber(minutes)
  text = text and Channel.Unsober(text) or ""
  text = Clean(dp and gsub(text, " %(for shop items worth %d+ DP%)$", "") or text)

  local run = ReadRun(tail or "", category)


  -- before there were requests, people wrote them as offers
  if not run and not dp and match(text, "^[wW][tT][bB]%A+%w") and not TP.AboutShop({ category = category, text = text }) then
    run = { look = true }
  end

  text = run and run.look and gsub(text, "^[wW][tT][bB]%A+", "") or text

  if not place or place > PLACES or gold > MOST or text == "" or dp and (dp < 1 or dp > MOST_DP) then
    return
  end

  local key = sender .. "/" .. place

  if posts[key] or Count() < LIST then
    local one = { who = sender, place = place, category = TP.SERVICES[category] and category or #TP.SERVICES, gold = gold, dp = dp, each = each == "1",
      since = Channel.Time() - min(minutes, 100000) * 60, heard = GetTime(), text = text, public = match(more, "^p") ~= nil, away = Channel.Away(), run = run }

    -- older versions could ask for things from the shop without an exact price. The rules don't allow that, so it isn't shown.
    posts[key] = (not TP.AboutShop(one) or TP.IsExact(one) and not (run and run.look)) and one or nil
    TP.Changed()

    if not posts[key] then
      return
    end

    -- The same one of somebody who's offline: that's another character of this player.
    for other, post in pairs(Channel.Away() and {} or posts) do
      if post.away and post.text == text and post.gold == gold and post.dp == dp and post.who ~= sender then
        posts[other] = nil
        TP.DropHeld(post.who, "offer" .. post.place)
      end
    end

    return true
  end
end)

Channel.On("gone", function(rest, sender)
  local place = match(rest, "^(%d);%?")

  if place then
    posts[sender .. "/" .. place] = nil
    TP.Changed()
  end
end)

-- Up to 1.4 every character had posts of its own. The newest three of all of them stay, those on the list first.
local function Gather()
  local all, seen, more = {}, {}, 0

  for _, person in pairs(TP.realm.people) do
    for _, post in pairs(type(person.services) == "table" and person.services or {}) do
      if type(post) == "table" and type(post.text) == "string" and type(post.since) == "number" then
        all[#all + 1] = post
      end
    end

    person.services = nil
  end

  table.sort(all, function(a, b)
    if (a.on or false) ~= (b.on or false) then
      return a.on or false
    elseif a.since ~= b.since then
      return a.since > b.since
    end

    return a.text < b.text
  end)

  for _, post in ipairs(all) do
    local key, free = format("%s/%s/%s", tostring(post.category), tostring(post.gold), post.text), nil

    for place = PLACES, 1, -1 do
      free = not Mine()[place] and place or free
    end

    if not seen[key] and free then
      Mine()[free] = post
    elseif not seen[key] then
      more = more + 1
    end

    seen[key] = true
  end

  if more > 0 then
    TP.After(18, function()
      TP.Say("Your services belong to all of your characters now, three in all. You had %d more on them, so the newest three have stayed.", more)
    end)
  end
end

TP.OnStart(function()
  Gather()

  local back, late, longest = 0, 0, 0

  for _, post in pairs(Mine()) do
    if type(post) == "table" then
      post.run = TP.CleanRun(post.run, post.category)
    end
  end

  for place, post in pairs(Mine()) do
    if type(place) ~= "number" or place < 1 or place > PLACES or type(post) ~= "table" or type(post.text) ~= "string"
      or type(post.gold) ~= "number" or type(post.category) ~= "number" or type(post.since) ~= "number" or post.dp ~= nil and type(post.dp) ~= "number" then
      Mine()[place] = nil
    elseif TP.Offered(post) and not TP.RunOver(TP.CleanRun(post.run, post.category)) then
      local away = post.only and time() - (TP.me.left or 0) or TP.Away()

      longest = max(longest, away)

      -- last week's offer may not be one today
      if away > RETURN then
        post.on, late = false, late + 1
      else
        back = back + 1
      end
    end
  end

  if longest > 600 then
    TP.After(16, function()
      for _, one in ipairs({ { late, "off the list.", "puts it back", "puts them back" }, { back, "on the list again.", "changes it", "changes them" } }) do
        if one[1] > 0 then
          TP.Say("%s %s /mtp services %s.", one[1] == 1 and "Your service is" or format("Your %d services are", one[1]), one[2], one[one[1] == 1 and 3 or 4])
        end
      end
    end)
  end

  for _, post in pairs(Mine()) do
    if TP.Offered(post) then
      Channel.Want()
    end
  end
end)
