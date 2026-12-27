-- The services list: players offer runs, Torment unlocks, crafting and other things for gold, and everybody with this panel sees it.
--
-- The posts travel through the hidden channel, see Channel.lua:
--   offer;<1-3>;<category>;<gold>;<1: a slot, 0: in all>;<minutes since it was posted>;<text>;?
--   gone;<1-3>;?               taken off the list
-- Every player has three places, and everybody else only listens to those three, so nobody can fill the list.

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

local posts = {}                        -- of others, by "name/place": { who, place, category, gold, each, since, heard, text }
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

-- Your own posts: place -> { category, gold, each, text, since, on }. on: it's on the list, otherwise it only waits here.

local function Mine()
  return TP.me.services
end

local function Count()
  local count = 0

  for _ in pairs(posts) do
    count = count + 1
  end

  return count
end

Channel.Counts(Count)

for place = 1, PLACES do
  Channel.Post("offer" .. place, function()
    local post = Mine()[place]

    return post and post.on and format("offer;%d;%d;%d;%d;%d;%s;?", place, post.category, post.gold, post.each and 1 or 0,
      max(0, floor((time() - post.since) / 60)), Channel.Sober(post.text)) or nil
  end)
end

-- Puts a post on the list, a new one or in the place of an old one. Returns true, or false and why not.
function TP.PutPost(place, category, gold, each, text)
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
    text = text, since = time(), on = true }
  Channel.Want()
  Channel.Soon("offer" .. place)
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
    post.since = time()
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
    if post.on or category == "mine" then
      Add({ who = TP.name, place = place, category = post.category, gold = post.gold, each = post.each, since = post.since,
        text = post.text, on = post.on, mine = true })
    end
  end

  for _, post in pairs(posts) do
    if not hidden[post.who] then
      Add(post)
    end
  end

  table.sort(list, function(a, b)
    if (a.mine or false) ~= (b.mine or false) then
      return a.mine or false
    elseif a.mine then
      return a.place < b.place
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
      each = each == "1", since = time() - min(minutes, 100000) * 60, heard = GetTime(), text = text }
    TP.Changed()
  end
end)

Channel.On("gone", function(rest, sender)
  local place = match(rest, "^(%d);%?")

  if place then
    posts[sender .. "/" .. place] = nil
    TP.Changed()
  end
end)

Channel.OnLeft(function(name)
  for key, post in pairs(posts) do
    if lower(post.who) == lower(name) then
      posts[key] = nil
      TP.Changed()
    end
  end
end)

-- what hasn't been heard for a while is gone
local function Sweep()
  TP.After(5, Sweep)

  local oldest = GetTime() - Channel.Again() * 2.6

  for key, post in pairs(posts) do
    if post.heard < oldest then
      posts[key] = nil
      TP.Changed()
    end
  end
end

TP.OnStart(function()
  local away, count = time() - (TP.me.left or 0), 0
  local late = away > RETURN

  for place, post in pairs(Mine()) do
    if type(place) ~= "number" or place < 1 or place > PLACES or type(post) ~= "table" or type(post.text) ~= "string"
      or type(post.gold) ~= "number" or type(post.category) ~= "number" or type(post.since) ~= "number" then
      Mine()[place] = nil
    elseif post.on then
      count, post.on = count + 1, not late        -- last week's offer may not be one today
    end
  end

  if count > 0 and away > 600 then
    TP.After(16, function()
      TP.Say("%s %s /mtp services %s.", count == 1 and "Your service is" or format("Your %d services are", count), late and "off the list."
        or "on the list again.", late and (count == 1 and "puts it back" or "puts them back") or count == 1 and "changes it" or "changes them")
    end)
  end

  for _, post in pairs(Mine()) do
    if post.on then
      Channel.Want()
    end
  end

  TP.After(5, Sweep)
end)
