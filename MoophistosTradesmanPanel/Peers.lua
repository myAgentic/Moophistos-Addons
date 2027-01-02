-- The player market: what players want from each other (WTB) and what they have for sale (WTS). For rare tomes and other things that are worth too much for the
-- auction house, because that takes a fee and because most of them never get there.
--
-- The posts travel through the hidden channel, see Channel.lua:
--   item;<1-5>;<1: wants it, 2: sells it>;<item, with its affix after a ":">;<how many>;<gold for each, 0: ask>;<minutes since it was posted>;<note>;?p
--   itemgone;<1-5>;?           taken off the list
-- Every player has five places, and everybody else only listens to those five. The p at the end is for things from Ebonhold's shop: it was said in the world chat with its exact price, see
-- Public.lua.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format, gsub, lower, match, sub = string.format, string.gsub, string.lower, string.match, string.sub

local Channel = TP.Channel
local PLACES = 5                        -- posts that a player can have
local LETTERS, BYTES = 40, 120          -- how long a note can be
local MOST, MANY = 214748, 9999         -- gold that a character can carry, and pieces in one post
local LIST = 600                        -- posts that are kept
local RETURN = 3 * 86400                -- seconds after a logout in which your posts come back by themselves
local SEEN = 86400                      -- the chat tells you about the same post once in that time

TP.PEER_PLACES, TP.PEER_LETTERS = PLACES, LETTERS

-- of others, by "name/place": { who, place, want, key, count, gold, since, heard, text, public, away = since when he's offline }
local posts = {}
local told = {}                         -- "name/place/item" -> when the chat has said it

-- one line without anything that the game or this list reads as a sign of its own
local function Clean(text)
  text = strtrim((gsub(gsub(tostring(text or ""), "[%c|;^~]", " "), "%s+", " ")))

  local letters = 0

  for at in string.gmatch(text, "()[^\128-\191]") do
    letters = letters + 1

    if letters > LETTERS or at > BYTES then
      return strtrim(sub(text, 1, at - 1))
    end
  end

  return text
end

TP.CleanPeer = Clean

local function Mine()
  return TP.me.goods
end

local function Count()
  local count = 0

  for _ in pairs(posts) do
    count = count + 1
  end

  return count
end

Channel.Keeps(posts)

for place = 1, PLACES do
  Channel.Post("item" .. place, function()
    local post = Mine()[place]

    return TP.Offered(post) and format("item;%d;%d;%s;%d;%d;%d;%s;?%s", place, post.want and 1 or 2, post.key, post.count, post.gold, max(0, floor((time() - post.since) / 60)),
      Channel.Sober(post.text or ""), TP.AboutShop(post) and "p" or "") or nil
  end)
end

-- it's on the list now, or it isn't any more
local function Update(place)
  if TP.Offered(Mine()[place]) then
    Channel.Want()
    Channel.Soon("item" .. place)
  else
    Channel.Stop("item" .. place, format("itemgone;%d;?", place))
  end
end

-- the name of an item, as far as somebody knows it, and its quality
function TP.PeerName(post)
  if post.vees then
    return TP.Plural(post.count, "V affix", "V affixes"), 4
  end

  local name, quality = TP.Thing(post.key)

  if not name then
    local tome = TP.Tome(TP.Id(post.key))

    name, quality = tome and tome.name or post.name, tome and tome.quality or quality
  end

  return name or "Item " .. (TP.Id(post.key) or "?"), quality or 1
end

function TP.PeerPrice(post, each)
  return post.gold == 0 and "Ask" or format("%s|cffffd700g|r%s", TP.Number(post.gold), each and post.count > 1 and " each" or "")
end

-- Puts a post on the list, a new one or in the place of an old one. Returns its place, or nil and why not.
-- want: true = you want it, false = you sell it. lasso: it came from a lasso, and goes with it.
function TP.PutPeer(place, want, key, count, gold, text, name, lasso)
  local id = TP.Id(key)

  count, gold = floor(tonumber(count) or 1), floor(tonumber(gold) or 0)

  if not id then
    return nil, "Pick the item first. Type a part of its name, or click it with Shift."
  elseif TP.Tome(id) and TP.Binds(id) then
    return nil, "That tome binds when it's picked up, so nobody can sell one."
  elseif count < 1 or count > MANY then
    return nil, format("Between 1 and %s pieces, please.", TP.Number(MANY))
  elseif gold > MOST then
    return nil, format("Nobody can carry more than %s gold.", TP.Number(MOST))
  elseif gold < 1 and TP.InShop(key) then
    return nil, "That's from Ebonhold's shop, and for those things the rules want an exact price. Put in how much gold for each."
  end

  -- the same thing once more changes the post that's there
  for number, post in pairs(Mine()) do
    if not place and post.key == key and post.want == (want and true or false) then
      place = number
    end
  end

  for number = 1, PLACES do
    place = place or not Mine()[number] and number or nil
  end

  if not place then
    return nil, format("You have %d posts already, that's the most. Delete one first.", PLACES)
  end

  Mine()[place] = { want = want and true or false, key = key, name = name or (TP.Thing(key)), count = count, gold = gold, text = Clean(text), since = time(), on = true, lasso = lasso or nil,
    said = Mine()[place] and Mine()[place].said }
  Update(place)
  TP.Changed()

  return place
end

-- takes one off the list, or puts it up again
function TP.SwitchPeer(place, on)
  local post = Mine()[place]

  if not post or post.on == on then
    return
  end

  post.on = on

  if on then
    post.since = time()
  end

  Update(place)
  TP.Changed()
end

function TP.DropPeer(place)
  TP.SwitchPeer(place, false)
  Mine()[place] = nil
  TP.Changed()
end

-- your own post for an item, or nil: { place, post }
function TP.MyPeer(key, want)
  for place, post in pairs(Mine()) do
    if post.want == (want and true or false) and (post.key == key or TP.Id(post.key) == tonumber(key)) then
      return place, post
    end
  end
end

-- The lasso is off, or it has caught something: the request that came with it goes, too. copper: it only pays something else now, and so does the request.
function TP.LassoPeer(item, copper)
  local place, post = TP.MyPeer(tostring(item), true)

  if post and post.lasso and copper then
    local gold = max(1, floor(copper / 10000))

    if post.gold ~= gold then
      post.gold = gold

      if post.on then
        Update(place)
      end

      TP.Changed()
    end
  elseif post and post.lasso then
    TP.DropPeer(place)
  end

  -- whether other players should hear about it, nobody needs to know any more
  if not copper then
    TP.UI.CloseQuestion("peer" .. item)
  end
end

-- An offer for something that you've had and don't have any more: it's sold, or gone. It comes off the list, so that nobody whispers for nothing. What you only make when somebody
-- wants it stays.
local missed = {}                       -- place -> how often in a row it wasn't there. Something can be on its way from the mail into the bags.

local function Gone()
  for place, post in pairs(Mine()) do
    local _, sum = nil, 1

    if post.on and not post.want then
      _, sum = TP.WhereIs(post.key)
      post.had = post.had or sum > 0 or nil
    end

    missed[place] = sum == 0 and post.had and (missed[place] or 0) + 1 or nil

    if (missed[place] or 0) >= 4 then
      missed[place], post.had = nil, nil
      TP.SwitchPeer(place, false)
      TP.Say("You don't have %s any more, so your offer is off the player market.", post.name or "it")
    end
  end
end

TP.Gone = Gone

-- how many posts you have
function TP.PeerCount()
  local count = 0

  for _ in pairs(Mine()) do
    count = count + 1
  end

  return count
end

-- How many you have that you could really give to somebody: nothing that's bound to you, and no quest items. What other characters and the bank have can't be looked at from
-- here, so that counts when the game says that this kind of thing isn't bound by itself. Returns the number, and who has it when that's not you.
local function Tradable(key)
  local list, sum = TP.WhereIs(key)
  local id, bound, mine = TP.Id(key), 0, 0

  if sum == 0 then
    return nil
  end

  TP.EachItem(function(bag, slot, link, count)
    if TP.Id(TP.Key(link)) == id then
      local look = TP.Look(bag, slot)

      mine = mine + count
      bound = bound + ((look.bound or look.quest) and count or 0)
    end
  end)

  -- one piece here is bound: the others are of the same kind
  if bound > 0 then
    return nil
  end

  for _, one in ipairs(mine == 0 and list or {}) do
    if one.who and one.who ~= TP.name then
      return sum, one.who
    end
  end

  return sum
end

-- Is this post something for you? For a request: how many of it you have, on all of your characters. For an offer: why you'd want it.
local fits, fitsAt = {}, nil
local owners = {}                       -- which other character has it

function TP.PeerOwner(post)
  return owners[(post.want and "1" or "2") .. post.key]
end

function TP.PeerFits(post)
  if post.mine then
    return nil
  elseif post.vees then
    local count = TP.VeesFit(post)

    return count > 0 and count or nil
  elseif fitsAt ~= TP.turn then
    fits, fitsAt = {}, TP.turn
  end

  local name = (post.want and "1" or "2") .. post.key

  if fits[name] == nil then
    local id, good = TP.Id(post.key), nil

    if post.want then
      good, owners[name] = Tradable(post.key)
    else
      good = TP.Lasso(id) and "your lasso" or TP.IsWished(id) and "your wishlist" or TP.me.track[id] and "what you farm" or TP.MyPeer(post.key, true) and "your request" or nil
    end

    fits[name] = good or false
  end

  return fits[name] or nil
end

-- The list, the newest first. what: "want", "sell", "you" = those that fit you, "mine", or nil for all. words: that are in the name, the note or the player's name.
function TP.Peers(what, words)
  local list = {}

  local function Add(post)
    if (not what or what == "want" and post.want or what == "sell" and not post.want or what == "mine" and post.mine or what == "you" and TP.PeerFits(post)) and (TP.HasWord((TP.PeerName(post)), words)
      or TP.HasWord(post.text, words) or TP.HasWord(post.who, words) or post.vees and TP.HasVee(post, words)) then
      list[#list + 1] = post
    end
  end

  for place, post in pairs(Mine()) do
    -- one that isn't on the list only shows among your own
    if TP.Offered(post) or what == "mine" then
      Add({ who = TP.name, place = place, want = post.want, key = post.key, name = post.name, count = post.count, gold = post.gold, since = post.since, text = post.text or "", said = post.said, on = post.on, mine = true })
    end
  end

  local vees = TP.VeesPost()

  if vees and (vees.on or what == "mine") then
    Add(vees)
  end

  for _, kind in ipairs({ posts, TP.VeesOffers() }) do
    for _, post in pairs(kind) do
      if not TP.IsHidden(post.who) and (not post.away or TP.opt.offline) then
        Add(post)
      end
    end
  end

  table.sort(list, function(a, b)
    if (a.mine or false) ~= (b.mine or false) then
      return a.mine or false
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

local WORTH, EVERY = 500, 300           -- gold that a request has to bring before it's worth a line in the chat, and seconds between two lines
local lineAt, others = -9999, 0         -- when the last line came, and how many more there have been since then

local function Tell(post)
  local fit = TP.PeerFits(post)
  local mark = format("%s/%d/%s", post.who, post.place, post.key)

  if not fit or not TP.opt.peernews or TP.IsHidden(post.who) or told[mark] and GetTime() - told[mark] < SEEN then
    return
  elseif not TP.IsPublic(post) or post.want and post.gold > 0 and post.gold * post.count < WORTH then
    -- the market is for things that are worth a trip
    return
  end

  told[mark] = GetTime()

  -- one line for all of them, and then it's quiet for a while
  if GetTime() - lineAt < EVERY then
    others = others + 1
    return
  end

  lineAt = GetTime()

  local name, quality = TP.PeerName(post)
  local price = post.gold > 0 and format(" for %s gold%s", TP.Number(post.gold), post.count > 1 and " each" or "") or ""

  if post.want then
    TP.Say("%s wants %s%s, and you have it. /mtp players shows it.", post.who, TP.Colored(name, quality), price)
  else
    TP.Say("%s sells %s%s, it's on %s. /mtp players shows it.", post.who, TP.Colored(name, quality), price, fit)
  end
end

Channel.On("item", function(rest, sender)
  local place, kind, key, count, gold, minutes, text, more = match(rest, "^([1-9]);([12]);(%d+:?%-?%d*);(%d+);(%d+);(%d+);([^;]*);%?(%w*)")

  place, count, gold, minutes = tonumber(place), tonumber(count), tonumber(gold), tonumber(minutes)

  if not place or place > PLACES or not TP.Id(key) or count < 1 or count > MANY or gold > MOST then
    return
  end

  local name = sender .. "/" .. place
  local old = posts[name]

  -- older versions could leave the price open for things from the shop, too. The rules don't allow that, so it isn't shown.
  if gold < 1 and TP.InShop(key) then
    posts[name] = nil
    TP.Changed()
    return
  end

  if old or Count() < LIST then
    posts[name] = { who = sender, place = place, want = kind == "1", key = gsub(key, ":$", ""), count = count, gold = gold, since = Channel.Time() - min(minutes, 100000) * 60, away = Channel.Away(), heard = GetTime(),
      text = Clean(Channel.Unsober(text)), public = match(more, "^p") ~= nil }
    TP.Changed()

    if not Channel.Away() and (not old or old.key ~= posts[name].key or old.want ~= posts[name].want) then
      -- the game may have to ask the server for its name first
      TP.Icon(key)
      TP.After(1.5, function()
        if posts[name] then
          Tell(posts[name])
        end
      end)
    end

    return true
  end
end)

Channel.On("itemgone", function(rest, sender)
  local place = match(rest, "^(%d);%?")

  if place then
    posts[sender .. "/" .. place] = nil
    TP.Changed()
  end
end)

local function Sweep()
  TP.After(5, Sweep)
  Gone()

  if others > 0 and GetTime() - lineAt >= EVERY then
    TP.Say("%s on the player market for you. /mtp players shows them.", TP.Plural(others, "more post"))
    lineAt, others = GetTime(), 0
  end
end

-- What somebody could mean who types these words: { { key, name, quality, have }, ... }, eight at the most. Without words: for a request what's on your wishlist,
-- for an offer the most valuable things in your bags.
function TP.PeerIdeas(want, words)
  local list, seen = {}, {}

  words = strtrim(words or "")

  local function Add(key, name, quality, have, worth)
    if name and not seen[key] and (words == "" or TP.HasWord(name, words)) then
      seen[key] = true
      list[#list + 1] = { key = key, name = name, quality = quality or 1, have = have, worth = worth or 0 }
    end
  end

  -- what you have in your bags and can give away
  if not want then
    for bag = 0, 4 do
      for slot = 1, GetContainerNumSlots(bag) do
        local link = GetContainerItemLink(bag, slot)
        local key = link and TP.Key(link)

        if key and not TP.Look(bag, slot).bound and not TP.Look(bag, slot).quest then
          local name, quality = TP.Thing(key)

          if words ~= "" or (quality or 0) >= 2 then
            Add(key, name, quality, GetItemCount(TP.Id(key)), TP.Fair(key) or 0)
          end
        end
      end
    end
  end

  if want or words ~= "" then
    for _, tome in ipairs(TP.Tomes()) do
      if words ~= "" or TP.IsWished(tome.item) or TP.Lasso(tome.item) then
        Add(tostring(tome.item), GetItemInfo(tome.item) or tome.name, tome.quality, nil, TP.Lasso(tome.item) and 1e12 or TP.TomeWorth(tome.item) or 0)
      end
    end
  end

  -- everything else that was ever for sale
  if #words >= 3 then
    for key in pairs(TP.realm.prices) do
      if #list >= 60 then
        break
      end

      -- the price of an affix ("V44") belongs to no single thing
      if TP.Id(key) then
        local name, quality = TP.Thing(key)

        Add(key, name, quality, nil, 0)
      end
    end
  end

  table.sort(list, function(a, b)
    if (a.have ~= nil) ~= (b.have ~= nil) then
      return a.have ~= nil
    elseif a.worth ~= b.worth then
      return a.worth > b.worth
    end

    return a.name < b.name
  end)

  for index = #list, 9, -1 do
    list[index] = nil
  end

  return list
end

-- a good price to begin with, in gold, and what it's from: what the auction house usually takes, or what builds would give for a tome
function TP.PeerAdvice(key)
  local fair = TP.Fair(key)
  local worth = TP.Tome(TP.Id(key)) and TP.TomeWorth(TP.Id(key)) or nil
  local copper = max(fair or 0, worth or 0)

  if copper < 10000 then
    return nil
  end

  return floor(copper / 10000), (worth or 0) > (fair or 0) and "that's what it's worth to those who need it for a build" or "that's what it usually costs at the auction house"
end

TP.OnStart(function()
  local away, count = time() - (TP.me.left or 0), 0
  local late = away > RETURN

  for place, post in pairs(Mine()) do
    if type(place) ~= "number" or place < 1 or place > PLACES or type(post) ~= "table" or type(post.key) ~= "string" or not TP.Id(post.key) or type(post.gold) ~= "number" or type(post.count) ~=
      "number" or type(post.since) ~= "number" then
      Mine()[place] = nil
    elseif post.on then
      count, post.on = count + 1, not late        -- last week's offer may not be one today
    end
  end

  if count > 0 then
    if not late then
      Channel.Want()
    end

    if away > 600 then
      TP.After(18, function()
        TP.Say("%s %s /mtp players shows %s.", count == 1 and "Your post on the player market is" or format("Your %d posts on the player market are", count), late and "off the list."
          or "on the list again.", count == 1 and "it" or "them")
      end)
    end
  end

  TP.After(5, Sweep)
end)
