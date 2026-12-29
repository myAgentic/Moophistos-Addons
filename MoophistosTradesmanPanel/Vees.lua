-- V affixes for sale. Whoever has learned an affix at rank V can put it onto gear that isn't bound to anybody yet, as often as he likes. The buyer brings the gear, takes the affix out again at the
-- anvil, and then he knows it, too. So one offer is enough for all of them: one click, and everybody with this panel sees which ones somebody knows, and what each of them costs.
--
-- The offer travels through the hidden channel, see Channel.lua:
--   affix;<gold for each, 0: ask>;<minutes since it was posted>;<which ones>;<note>;?
--   affixgone;?                taken off the list
-- Which ones: one sign for six affixes, by Ebonhold's numbers for them, see Pack. A character has one such offer, and it shows on the player market among the others, see Peers.lua.
-- There's no S in these two words, because a drunk character says "sh" for it.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local find, format, gsub, match, sub = string.find, string.format, string.gsub, string.match, string.sub

local Channel = TP.Channel
-- 64 signs, without the S for the same reason
local SIGNS = "0123456789ABCDEFGHIJKLMNOPQRTUVWXYZabcdefghijklmnopqrtuvwxyz+-*="
local LONGEST = 120                     -- so many of them are read
local MOST = 214748                     -- gold that a character can carry
local LIST = 300                        -- offers that are kept
local RETURN = 3 * 86400                -- seconds after a logout in which yours comes back by itself
local SEEN, EVERY = 86400, 300          -- seconds until the chat tells you about the same player again, and between two such lines

-- of others, by name: { who, place = 0, vees = { [family] = true }, count, gold, since, away, heard, text }
local offers = {}
local told, toldAt = {}, -9999

Channel.Keeps(offers)

-- { [44] = true, ... } as signs, and back. Ebonhold's numbers begin with 0. The second one also says how many there are, and nil when it's no such text.
local function Pack(families)
  local sums, last, signs = {}, 0, {}

  for family in pairs(families) do
    local at = floor(family / 6) + 1

    sums[at], last = (sums[at] or 0) + 2 ^ (family % 6), max(last, at)
  end

  for at = 1, last do
    local value = sums[at] or 0

    signs[at] = sub(SIGNS, value + 1, value + 1)
  end

  return table.concat(signs)
end

local function Unpack(text)
  local families, count = {}, 0

  for at = 1, min(#text, LONGEST) do
    local value = find(SIGNS, sub(text, at, at), 1, true)

    if not value then
      return nil
    end

    for place = 0, 5 do
      if floor((value - 1) / 2 ^ place) % 2 == 1 then
        families[(at - 1) * 6 + place], count = true, count + 1
      end
    end
  end

  return families, count
end

TP.PackVees, TP.UnpackVees = Pack, Unpack

-- Yours: { on, posted = it was on the list once, gold, text, since, skip = { [family] = true for those that you don't offer }, known = the ones on the list as signs, turn = where the next line for the world chat begins }
local function Mine()
  return TP.me.vees
end

-- Those that this character knows at rank V: { affix, ... }, the most valuable first, and how many of them are offered. nil when the game hasn't said yet what you know. all: with those that you
-- don't offer.
local cache
local wanted = {}                       -- what your build is missing, see Wanted
local found = {}                        -- what the last search has found, see TP.HasVee

-- Is this list still good? It isn't when something has changed that it's made of, or when you've learned an affix.
local function Fresh(list)
  local from = type(_G.ExtractionService) == "table" and _G.ExtractionService.learnedAffixes or nil

  if list and list.turn == TP.turn and list.from == from then
    return true
  end

  return false, from
end

function TP.MyVees(all)
  local fresh, from = Fresh(cache)

  if not fresh then
    cache = { turn = TP.turn, from = from, list = {}, worth = {} }

    for _, affix in ipairs(TP.Affixes()) do
      local knows = TP.KnowsAffix(affix.key)

      if knows == nil then
        cache.list = nil
        break
      elseif knows and tonumber(affix.family) then
        cache.list[#cache.list + 1], cache.worth[affix] = affix, TP.Fair(affix.key) or 0
      end
    end

    local worth = cache.worth

    table.sort(cache.list or {}, function(a, b)
      if worth[a] ~= worth[b] then
        return worth[a] > worth[b]
      end

      return a.name < b.name
    end)
  end

  if not cache.list then
    return nil
  end

  local skip, list, count = Mine() and Mine().skip or {}, {}, 0

  for _, affix in ipairs(cache.list) do
    count = count + (skip[affix.family] and 0 or 1)

    if all or not skip[affix.family] then
      list[#list + 1] = affix
    end
  end

  return list, count
end

local function Update()
  if Mine() and Mine().on and Mine().known ~= "" then
    Channel.Want()
    Channel.Soon("vees")
  else
    Channel.Stop("vees", "affixgone;?")
  end
end

Channel.Post("vees", function()
  local post = Mine()

  return post and post.on and (post.known or "") ~= "" and format("affix;%d;%d;%s;%s;?", post.gold, max(0, floor((time() - post.since) / 60)), post.known, Channel.Sober(post.text or "")) or nil
end)

-- what's on the list is always what you know right now, also when you've just learned one more
local function Count()
  local post, list = Mine(), TP.MyVees(true)

  -- Nobody forgets an affix. When there are none all of a sudden, the game just hasn't said it yet.
  if not post or not list or #list == 0 then
    return
  end

  local families = {}

  for _, affix in ipairs(list) do
    families[affix.family] = not post.skip[affix.family] or nil
  end

  local known = Pack(families)

  if known ~= post.known then
    post.known = known

    if post.on then
      Update()
      TP.Changed()
    end
  end
end

-- Puts all of them on the list. Returns true, or nil and why not.
function TP.PutVees(gold, text)
  local list, count = TP.MyVees()

  gold = floor(tonumber(gold) or 0)

  if not list then
    return nil, "The game hasn't said yet which affixes you know. Try again in a moment."
  elseif count < 1 then
    return nil, "Tick at least one of them first."
  elseif gold > MOST then
    return nil, format("Nobody can carry more than %s gold.", TP.Number(MOST))
  end

  local old = Mine()

  TP.me.vees = { on = true, posted = true, gold = gold, text = TP.CleanPeer(text), since = time(), skip = old and old.skip or {}, turn = old and old.turn or 0 }
  Count()
  Update()
  TP.Changed()

  return true
end

-- takes the offer off the list, or puts it up again
function TP.SwitchVees(on)
  local post = Mine()

  if post and post.on ~= on then
    post.on = on
    post.since = on and time() or post.since
    Count()
    Update()
    TP.Changed()
  end
end

function TP.DropVees()
  TP.SwitchVees(false)
  TP.me.vees = nil
  TP.Changed()
end

-- one that you don't offer, or offer after all
function TP.SkipVee(affix, skip)
  -- without an offer it's only remembered for the next one
  TP.me.vees = Mine() or { on = false, gold = 0, text = "", since = time(), skip = {}, turn = 0 }
  Mine().skip[affix.family] = skip and true or nil
  Count()
  TP.Changed()
end

-- Yours the way the page shows posts, or nil. draft: also when you've never put one up, with what it would be.
function TP.VeesPost(gold, text)
  local post, _, count = Mine(), TP.MyVees()

  if gold or post and post.posted then
    return { who = TP.name, mine = true, place = 0, want = false, vees = post and Unpack(post.known or "") or {}, count = count or 0, gold = floor(tonumber(gold) or post and post.gold or 0), text = text or post and post.text or "",
      since = post and post.since or time(), on = post and post.on or false }
  end
end

-- all of the others, with those that are offline
function TP.VeesOffers()
  return offers
end

-- the ones that your build wants, that your class can have, and that you don't know yet, by Ebonhold's numbers
local function Wanted()
  local fresh, from = Fresh(wanted)

  if not fresh then
    local list = {}

    for _, affix in ipairs(TP.Affixes()) do
      if TP.BuildWants(affix.key) == "new" and TP.AffixSuits(affix, TP.me.class) then
        list[#list + 1] = affix.family
      end
    end

    -- asking for the build can be what has changed it
    wanted = { turn = TP.turn, from = from, list = list }
  end

  return wanted.list
end

-- how many of those there are in an offer
function TP.VeesFit(post)
  local count = 0

  for _, family in ipairs(Wanted()) do
    count = count + (post.vees[family] and 1 or 0)
  end

  return count
end

-- the affixes of an offer: { affix, ... }, what your build wants and you don't know yet first, then the others that you could learn. The second one: how many your build wants.
function TP.VeesOf(post)
  local list, rank, count = {}, {}, 0

  for _, affix in ipairs(TP.Affixes()) do
    if post.vees[affix.family] then
      local wants = TP.BuildWants(affix.key) == "new" and TP.AffixSuits(affix, TP.me.class)

      list[#list + 1], count = affix, count + (wants and 1 or 0)
      rank[affix] = wants and 1 or TP.KnowsAffix(affix.key) and 4 or TP.AffixSuits(affix, TP.me.class) and 2 or 3
    end
  end

  table.sort(list, function(a, b)
    if rank[a] ~= rank[b] then
      return rank[a] < rank[b]
    end

    return a.name < b.name
  end)

  return list, count
end

-- is one of these words in the name of an affix that somebody offers?
function TP.HasVee(post, words)
  if (words or "") == "" then
    return true
  elseif found.words ~= words then
    found = { words = words }

    for _, affix in ipairs(TP.Affixes()) do
      if TP.HasWord(affix.name, words) then
        found[#found + 1] = affix.family
      end
    end
  end

  for _, family in ipairs(found) do
    if post.vees[family] then
      return true
    end
  end

  return false
end

-- who offers this one: { post, ... }, those who are here and the cheapest first
function TP.WhoOffers(family)
  local list = {}

  for _, post in pairs(offers) do
    if post.vees[family] and not TP.IsHidden(post.who) and (not post.away or TP.opt.offline) then
      list[#list + 1] = post
    end
  end

  table.sort(list, function(a, b)
    if (a.away ~= nil) ~= (b.away ~= nil) then
      return a.away == nil
    elseif (a.gold > 0) ~= (b.gold > 0) then
      return a.gold > 0
    elseif a.gold ~= b.gold then
      return a.gold < b.gold
    end

    return a.who < b.who
  end)

  return list
end

-- What the anvil takes for putting one on, when that's the same for all of these. Otherwise nil.
local function Anvil(list)
  local copper

  for _, affix in ipairs(list) do
    if not affix.on or copper and copper ~= affix.on then
      return nil
    end

    copper = affix.on
  end

  return copper
end

TP.VeesAnvil = Anvil

-- The line for the world chat. There's no room for all names, so it begins with other ones each time. Returns it, and how many names are in it.
function TP.VeesLine(post, bytes)
  local list = post.mine and TP.MyVees() or TP.VeesOf(post)

  if not list or #list == 0 then
    return nil, 0
  end

  local anvil = Anvil(list)
  local head = #list > 1 and format("WTS V affixes on your unbound gear, I know %d: ", #list) or "WTS a V affix on your unbound gear: "
  local tail = format(" - %s%s%s. Whisper me!", post.gold > 0 and format(#list > 1 and "%sg each" or "%sg", TP.Number(post.gold)) or "make me an offer", anvil and format(" + %s for the anvil", (gsub(TP.Coins(anvil), " ", ""))) or
    " + the anvil", (post.text or "") ~= "" and ", " .. (gsub(post.text, "%.$", "")) or "")
  local turn = Mine() and post.mine and (Mine().turn or 0) % #list or 0
  local names, count = "", 0

  for step = 1, #list do
    local name = gsub(list[(turn + step - 1) % #list + 1].name, " V$", "")
    local more = #list - step
    local text = names .. (count > 0 and ", " or "") .. name

    if #head + #text + (more > 0 and #format(" and %d more", more) or 0) + #tail > bytes then
      break
    end

    names, count = text, count + 1
  end

  -- a long note, and not a single name fits: without the note
  if count == 0 and (post.text or "") ~= "" then
    return TP.VeesLine(setmetatable({ text = "" }, { __index = post }), bytes)
  end

  return head .. names .. (count < #list and format("%s%d more", count > 0 and " and " or "", #list - count) or "") .. tail, count
end

-- it has been said, so the next one begins with the names after that
function TP.VeesSaid(count)
  local post, list = Mine(), TP.MyVees()

  if post and list and #list > 0 then
    post.turn = ((post.turn or 0) + count) % #list
  end
end

-- What others say

local function Tell(post)
  local count = TP.VeesFit(post)

  if count == 0 or not TP.opt.peernews or TP.IsHidden(post.who) or told[post.who] and GetTime() - told[post.who] < SEEN or GetTime() - toldAt < EVERY then
    return
  end

  told[post.who], toldAt = GetTime(), GetTime()
  TP.Say("%s puts V affixes onto gear%s, also %s. /mtp players shows it.", post.who, post.gold > 0 and format(" for %s gold each", TP.Number(post.gold)) or "",
    count == 1 and "one that your build wants" or format("%d that your build wants", count))
end

Channel.On("affix", function(rest, sender)
  local gold, minutes, signs, text = match(rest, "^(%d+);(%d+);([%w%+%-%*=]+);([^;]*);%?")
  local families, count = Unpack(signs or "?")

  gold, minutes = tonumber(gold), tonumber(minutes)

  if not families or count < 1 or gold > MOST then
    return
  end

  local old, others = offers[sender], 0

  for _ in pairs(old and {} or offers) do
    others = others + 1
  end

  if others < LIST then
    offers[sender] = { who = sender, place = 0, want = false, vees = families, count = count, gold = gold, since = Channel.Time() - min(minutes, 100000) * 60, away = Channel.Away(), heard = GetTime(),
      text = TP.CleanPeer(Channel.Unsober(text)) }
    TP.Changed()

    if not Channel.Away() and not old then
      TP.After(1.5, function()
        if offers[sender] then
          Tell(offers[sender])
        end
      end)
    end

    return true
  end
end)

Channel.On("affixgone", function(_, sender)
  offers[sender] = nil
  TP.Changed()
end)

local function Sweep()
  TP.After(5, Sweep)
  Count()
end

TP.OnStart(function()
  local post, away = Mine(), time() - (TP.me.left or 0)

  if post ~= nil and (type(post) ~= "table" or type(post.gold) ~= "number" or type(post.since) ~= "number" or type(post.skip) ~= "table") then
    TP.me.vees, post = nil, nil
  end

  if post and post.on then
    post.on = away <= RETURN            -- last week's offer may not be one today

    if post.on then
      Channel.Want()
    end

    if away > 600 then
      TP.After(20, function() TP.Say(post.on and "Your V affixes are for sale on the player market again. /mtp players shows it." or "Your V affixes are off the player market. /mtp players puts them on again.") end)
    end
  end

  TP.After(5, Sweep)
end)
