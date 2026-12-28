-- The services list: players offer runs, Torment unlocks, crafting and other things for gold, and everybody with this panel sees it.
--
-- The posts travel through the hidden channel, see Channel.lua:
--   offer;<1-3>;<category>;<gold>;<1: a slot, 0: in all>;<minutes since it was posted>;<text>;?
--   gone;<1-3>;?               taken off the list
-- Every player has three places, and everybody else only listens to those three, so nobody can fill the list. The three are for all of your characters together: the one
-- that you play says them, and a post can also be for one character alone.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, gsub, lower, match, sub = string.format, string.gsub, string.lower, string.match, string.sub

local Channel = TP.Channel
local PLACES = 3                        -- posts that a player can have
local LETTERS, BYTES = 70, 210          -- how long the text of a post can be. A line in the chat ends after 255 bytes.
local MOST = 214748                     -- gold that a character can carry
local LIST = 400                        -- posts that are kept, far more than anybody reads
local RETURN = 3 * 86400                -- seconds after a logout in which your posts come back by themselves

TP.SERVICES = {
  { "Torment", "Spell_Shadow_SoulLeech_3" },
  { "Raids", "INV_Misc_Head_Dragon_01" },
  { "Dungeons", "INV_Misc_Key_04" },
  { "Leveling", "Spell_Holy_WordFortitude" },
  { "Crafting", "Trade_BlackSmithing" },
  { "Other", "INV_Misc_Note_01" },
}
TP.POST_PLACES, TP.POST_LETTERS = PLACES, LETTERS

local posts = {}                        -- of others, by "name/place": { who, place, category, gold, each, since, heard, text, away = since when he's offline }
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

function TP.PostPrice(post)
  return post.gold == 0 and "Ask" or format("%s|cffffd700g|r%s", TP.Number(post.gold), post.each and " a slot" or "")
end

-- Your own posts: place -> { category, gold, each, text, since, on, only }. on: it's on the list, otherwise it only waits here. only: the one character that offers it, or nil
-- for all of yours.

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

    return TP.Offered(post) and format("offer;%d;%d;%d;%d;%d;%s;?", place, post.category, post.gold, post.each and 1 or 0,
      max(0, floor((time() - post.since) / 60)), Channel.Sober(post.text)) or nil
  end)
end

-- Puts a post on the list, a new one or in the place of an old one. only: the one character that offers it. Returns true, or false and why not.
function TP.PutPost(place, category, gold, each, text, only)
  text = Clean(text)
  gold = tonumber(gold) or 0

  if #text < 4 then
    return false, "Say what you offer, for example: Torment 10 unlock."
  elseif gold > MOST then
    return false, format("Nobody can carry more than %s gold.", TP.Number(MOST))
  end

  for number = 1, PLACES do
    place = place or not Mine()[number] and number or nil
  end

  if not place then
    return false, format("You have %d posts already, that's the most. Delete one first.", PLACES)
  end

  Mine()[place] = { category = TP.SERVICES[category] and category or #TP.SERVICES, gold = floor(gold), each = each and true or false,
    text = text, since = time(), on = true, only = only }
  Channel.Want()

  if TP.Offered(Mine()[place]) then
    Channel.Soon("offer" .. place)
  else
    Channel.Stop("offer" .. place, format("gone;%d;?", place))
  end

  TP.Changed()

  return true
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
    Channel.Want()
    Channel.Soon("offer" .. place)
  else
    Channel.Stop("offer" .. place, format("gone;%d;?", place))
  end

  TP.Changed()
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

-- The list: yours first, then the newest. category: only those, "mine": only yours, nil: all. words: that are in the text or the name.
function TP.Posts(category, words)
  local list = {}

  local function Add(post)
    if (not category or category == "mine" and post.mine or category == post.category) and (TP.HasWord(post.text, words)
      or TP.HasWord(post.who, words)) then
      list[#list + 1] = post
    end
  end

  for place, post in pairs(Mine()) do
    -- one that isn't on the list only shows among your own
    if TP.Offered(post) or category == "mine" then
      Add({ who = TP.name, place = place, category = post.category, gold = post.gold, each = post.each, since = post.since,
        text = post.text, on = post.on, only = post.only, mine = true })
    end
  end

  for _, post in pairs(posts) do
    if not hidden[post.who] and (not post.away or TP.opt.offline) then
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
  local place, category, gold, each, minutes, text = match(rest, "^([1-9]);(%d+);(%d+);([01]);(%d+);([^;]*);%?")

  place, category, gold, minutes = tonumber(place), tonumber(category), tonumber(gold), tonumber(minutes)
  text = text and Clean(Channel.Unsober(text)) or ""

  if not place or place > PLACES or gold > MOST or text == "" then
    return
  end

  local key = sender .. "/" .. place

  if posts[key] or Count() < LIST then
    posts[key] = { who = sender, place = place, category = TP.SERVICES[category] and category or #TP.SERVICES, gold = gold,
      each = each == "1", since = Channel.Time() - min(minutes, 100000) * 60, heard = GetTime(), text = text, away = Channel.Away() }
    TP.Changed()

    -- The same one of somebody who's offline: that's another character of this player.
    for other, post in pairs(Channel.Away() and {} or posts) do
      if post.away and post.text == text and post.gold == gold and post.who ~= sender then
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

  for place, post in pairs(Mine()) do
    if type(place) ~= "number" or place < 1 or place > PLACES or type(post) ~= "table" or type(post.text) ~= "string"
      or type(post.gold) ~= "number" or type(post.category) ~= "number" or type(post.since) ~= "number" then
      Mine()[place] = nil
    elseif TP.Offered(post) then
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
