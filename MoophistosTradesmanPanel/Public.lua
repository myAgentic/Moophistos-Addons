-- Offers for things from Ebonhold's shop have to be public. The rules of the server want their exact price in a public channel before anybody talks about the rest in private, and hiding
-- or haggling about it in whispers counts as griefing. So whatever is about the shop has an exact price here, one click says it in the world chat, and only when the server has shown that
-- line to everybody it goes on the lists. An order always goes by a price that one of the two has said in public. What was said, and when, is written down with the order.

local _, TP = ...

local ceil, floor = math.ceil, math.floor
local find, format, gmatch, gsub, lower, match = string.find, string.format, string.gmatch, string.gsub, string.lower, string.match

-- "Offering services for Shop items ('DP items')", from the GMs, in #rules on October 4, 2026
TP.PUBLIC = "https://discord.com/channels/1429854156444794884/1441055855867854981/1556233136512172095"

local LASTS = 3 * 86400                 -- what was said that long ago has to be said again
local ECHO = 8                          -- seconds until your own line has to be back from the server
local PEOPLE, LINES = 200, 3            -- players whose lines about the shop are remembered, and how many of each
local RULE = "Ebonhold's rules want an exact price in public for things from the shop."

local heard, count = {}, 0              -- name in small letters -> { { line, numbers, at, where }, ... }, the newest first
local waiting                           -- your line that's on its way: { kind, place, terms, line, where, shop }
local shop                              -- the numbers of all items that the shop has

-- What it is that somebody posts

local function Kind(one)
  return one.amount and "dp" or one.key and "item" or one.category and "service" or "want"
end

local function Goods(one)
  return type(one.items) == "table" and one.items or (TP.ReadGoods(one.items or ""))
end

function TP.InShop(key)
  if not shop then
    shop = {}

    for _, good in ipairs(TP.Goods()) do
      shop[good.item] = true
    end
  end

  return shop[TP.Id(key)] or false
end

-- does somebody talk about things from the shop? "DPS" is something else.
local function Talks(text)
  local plain = " " .. gsub(lower(text or ""), "[^%w]+", " ") .. " "

  if find(plain, " dp ", 1, true) or find(plain, "%ddp ") or find(plain, " donat") or find(plain, " shop item") then
    return true
  end

  for id in gmatch(text or "", "|Hitem:(%d+)") do
    if TP.InShop(id) then
      return true
    end
  end

  return false
end

-- is it about things from the shop? Then it needs an exact price, and it has to be public.
function TP.AboutShop(one)
  if one.vees then
    return false                        -- what somebody does with his own affixes isn't from the shop
  end

  local kind = Kind(one)

  if kind == "item" then
    return TP.InShop(one.key)
  elseif kind == "service" then
    return one.dp ~= nil or Talks(one.text)
  end

  return true
end

-- Does it say exactly what it costs? A post of somebody with an older version can have the number in its words, like "for 40 DP".
function TP.IsExact(one)
  if (one.price or 0) > 0 or (one.gold or 0) > 0 then
    return true
  elseif Kind(one) ~= "service" then
    return false
  end

  return (one.dp or 0) > 0 or one.who ~= nil and not one.mine and match(lower(one.text or ""), "%dk? ?dp") ~= nil
end

-- What was said in public

local function Terms(one)
  if one.vees then
    return { kind = "vees" }
  end

  local kind = Kind(one)

  return { kind = kind, price = one.price, amount = one.amount, items = kind == "want" and TP.WriteGoods(Goods(one)) or nil, key = one.key, want = one.want and true or false, gold = one.gold,
    count = one.count, text = kind == "service" and one.text or nil, dp = kind == "service" and one.dp or nil, each = one.each and true or false }
end

-- Is that still what was said? Less of it is fine, another price or something else isn't.
local function Covers(said, one)
  local kind = Kind(one)

  if said.kind ~= kind then
    return false
  elseif kind == "dp" then
    return said.price == one.price and one.amount <= (said.amount or 0)
  elseif kind == "want" then
    local known = TP.ReadGoods(said.items or "")

    for page, many in pairs(Goods(one)) do
      if many > (known[page] or 0) then
        return false
      end
    end

    return said.price == one.price
  elseif kind == "item" then
    return said.key == one.key and (said.want or false) == (one.want and true or false) and said.gold == one.gold and one.count <= (said.count or 0)
  end

  return said.text == one.text and said.gold == one.gold and said.dp == one.dp and (said.each or false) == (one.each and true or false)
end

-- a line without colors and links
local function Plain(line)
  return (gsub(gsub(gsub(gsub(line, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""), "|H.-|h", ""), "|h", ""))
end

-- all numbers of a line, "5k" as 5000
local function Numbers(line)
  local list = {}

  for number, thousand in gmatch(lower(Plain(line)), "(%d[%d,%.]*)(k?)") do
    if thousand == "k" then
      list[floor((tonumber((gsub(number, ",", "."))) or 0) * 1000 + 0.5)] = true
    else
      list[tonumber((gsub(number, "[,%.]", ""))) or 0] = true
    end
  end

  return list
end

-- the line in which somebody has said the price of his post, as far as this panel has heard it: { line, numbers, at, where }
local function HeardOf(one)
  local each = one.price or one.gold or 0
  local all = each * (one.amount or one.count or Kind(one) == "want" and one.dp or 1)

  if Kind(one) == "service" and one.dp then
    each, all = one.dp, one.dp
  end

  for _, line in ipairs(heard[lower(one.who or "")] or {}) do
    if time() - line.at < LASTS and (each == 0 or line.numbers[each] or line.numbers[all]) then
      return line
    end
  end
end

-- Has it been said in public the way it is now? What isn't about the shop doesn't need that.
function TP.IsPublic(one)
  if not TP.AboutShop(one) then
    return true
  elseif not TP.IsExact(one) then
    return false
  elseif one.who and not one.mine then
    return one.public and true or HeardOf(one) ~= nil
  end

  local said = one.said

  return type(said) == "table" and type(said.at) == "number" and time() - said.at < LASTS and Covers(said, one)
end

-- The price of an order has to be one that has been said in public, by one of the two, and so do the things in it. Returns { who, line, at, where }, or nil and why not.
-- role: what you do, "buy" or "sell"
function TP.PublicPrice(with, role, price, items)
  local mine = TP.MyTrade(role == "sell" and "dp" or "want")
  local theirs = role == "sell" and TP.Seeker(with) or role == "buy" and TP.Seller(with) or nil

  -- a request names what's wanted. An offer of DP is for whatever the buyer picks.
  local function Fits(one)
    local known = one.items and Kind(one) == "want" and Goods(one)

    for page, many in pairs(known and items or {}) do
      if many > (known[page] or 0) then
        return false
      end
    end

    return true
  end

  local wrong

  for _, one in ipairs({ mine or false, theirs or false }) do
    if one and one.price == price and TP.IsPublic(one) then
      if Fits(one) then
        local line = one ~= mine and HeardOf(one) or nil

        return { who = one == mine and TP.name or with, line = one == mine and one.said.line or line and Plain(line.line) or nil, at = one == mine and one.said.at or line and line.at or nil,
          where = one == mine and one.said.where or line and line.where or "world chat" }
      end

      wrong = one == mine and "That's more than your request says in public." or format("That's more than %s has asked for in public.", with)
    end
  end

  if wrong then
    return nil, wrong
  elseif theirs and theirs.price == price then
    return nil, format("%s hasn't said this price in the world chat yet. %s", with, RULE)
  elseif theirs then
    return nil, format("%s says another price in public now: %s gold for one DP.", with, TP.Number(theirs.price))
  elseif mine then
    return nil, format("This is for %s gold per DP, and your %s says %s. Ebonhold's rules don't allow another price in private. Say no, and they can ask again for the public one.", TP.Number(price),
      role == "sell" and "offer" or "request", TP.Number(mine.price))
  end

  return nil, format("Nobody of you has said this price in the world chat. %s", RULE)
end

-- the same for an order that's there already. What was public when somebody asked stays that.
function TP.OrderPublic(order)
  if type(order.public) == "table" then
    return order.public
  end

  return TP.PublicPrice(order.with, order.role, order.price, order.items)
end

-- Can one say yes to this order, as far as the rules about public prices go? Returns that, or false and why not. When both had agreed on it before, and only this panel has forgotten it
-- in a crash, that's what counts.
function TP.MayAgree(order)
  if order.again then
    return true
  end

  local public, why = TP.OrderPublic(order)

  return public ~= nil, why
end

-- that in words, for the agreement
function TP.PublicWords(public)
  return public.line and public.at and format("%s has said this price in public, in the %s at %s: \"%s\"", public.who, public.where or "world chat", TP.UTC(public.at), public.line) or
    format("%s has said this price in public, in the world chat.", public.who)
end

-- Saying it

local function Saved(kind, place)
  if kind == "dp" or kind == "want" then
    return TP.MyTrade(kind)
  end

  return (kind == "item" and TP.me.goods or TP.MyPosts())[place]
end

-- one of your posts, the way the lists have it
local function View(kind, place)
  local mine = Saved(kind, place)

  if not mine then
    return nil
  elseif kind == "want" then
    local items, dp = TP.ReadGoods(mine.items)

    return { who = TP.name, mine = true, items = items, dp = dp, price = mine.price, said = mine.said }
  end

  return setmetatable({ who = TP.name, mine = true, place = place }, { __index = mine })
end

-- Right after you've put something up, on the same click: says it in the world chat when the rules want that. kind: "dp", "want", "service" or "item". Returns whether it's on the list
-- right now. When it isn't, the player has been told what comes next.
function TP.GoPublic(kind, place)
  local one = View(kind, place)

  if not one or TP.IsPublic(one) then
    return true
  end

  local wait = TP.ShoutWait(kind, one)

  if wait > 0 then
    TP.Tell(format("Saved, but it has to go into the world chat first. In %d seconds you can click \"Say it in /world\".", ceil(wait)), true)
  else
    TP.Shout(kind, one)
  end

  return false
end

-- a line of yours is on its way, see Shout.lua
function TP.Await(kind, one, line, where)
  local this = { kind = kind, place = one.place, terms = Terms(one), line = line, where = where, shop = TP.AboutShop(one) }

  waiting = this
  TP.Tell(this.shop and format("Saying it in the %s. As soon as the server has it, your post is on the list.", where) or format("Saying it in the %s.", where))
  TP.After(ECHO, function()
    if waiting == this then
      waiting = nil
      TP.ShoutAgain()
      TP.Tell(format("The %s hasn't taken your line%s. Wait a moment, then click the button for /world once more.", where, this.shop and ", so your post isn't on the list yet" or ""), true)
      TP.Changed()
    end
  end)
end

local function Relist(kind, place)
  TP.Channel.Want()
  TP.Channel.Soon(kind == "item" and "item" .. place or kind == "service" and "offer" .. place or kind)
end

-- the server has shown it to everybody
local function Arrived()
  local this = waiting
  local one = Saved(this.kind, this.place)

  waiting = nil

  if not this.shop then
    TP.Tell("Sent to the world chat. So that nobody takes it for spam, the same one can go out again in three minutes.")
  elseif one then
    one.said = this.terms
    one.said.at, one.said.line, one.said.where = time(), Plain(this.line), this.where

    if TP.Offered(one) then
      Relist(this.kind, this.place)
    end

    TP.Tell(TP.Offered(one) and (TP.Channel.Trouble() and format("Said in the %s. Nobody sees it on the list yet, though.", this.where) or format("Said in the %s, and on the list now.",
      this.where)) or format("Said in the %s with its exact price.", this.where))
  end

  TP.Changed()
end

-- which public channel is it?
local function Where(channel, name)
  local base = lower(gsub(name and name ~= "" and name or channel or "", "^%d+%.%s*", ""))

  return match(base, "^world%-?%a?%a?$") and "world chat" or (match(base, "^trade") or match(base, "^handel") or match(base, "^commerce") or match(base, "^comercio")) and "trade chat" or nil
end

local function Hear(text, sender, _, channel, _, _, _, _, name)
  local where = Where(channel, name)

  if not where or not sender or sender == "" or type(text) ~= "string" then
    return
  end

  sender = lower(match(sender, "^[^%-]+") or sender)

  if sender == lower(TP.name) then
    -- Is it that line, or something else that you've said just now? Its letters can change on the way, when you're drunk, but its numbers don't.
    if waiting and gsub(match(Plain(text), "WT[SB].*$") or "", "%D", "") == gsub(match(Plain(waiting.line), "WT[SB].*$") or "", "%D", "") then
      Arrived()
    end
  elseif Talks(text) then
    local list = heard[sender]

    if not list then
      -- with so many of them the memory begins anew
      if count >= PEOPLE then
        heard, count = {}, 0
      end

      list, count = {}, count + 1
      heard[sender] = list
    end

    table.insert(list, 1, { line = text, numbers = Numbers(text), at = time(), where = where })
    list[LINES + 1] = nil
    TP.Changed()
  end
end

-- What of yours is about the shop and hasn't been said in public isn't on a list any more: it's from an older version, or it was said too long ago.
local function Remind()
  local list = {}

  local function Look(post, words)
    if type(post) == "table" and post.on and (not post.only or post.only == TP.name) and not TP.IsPublic(post) then
      list[#list + 1] = words
    end
  end

  local dp = TP.MyTrade("dp")

  Look(dp, dp and format("your %s DP for sale", TP.Number(dp.amount or 0)))
  Look(TP.MyTrade("want"), "your request for things from the shop")

  for _, post in pairs(TP.MyPosts()) do
    Look(post, format("your service \"%s\"", post.text or "?"))
  end

  for _, post in pairs(TP.me.goods) do
    Look(post, format("your post for %s", post.name or "an item"))
  end

  if #list > 0 then
    TP.Say("Not on the lists right now: %s. Ebonhold's rules want an exact price in the world chat for things from the shop. Open the post, and one click on \"Say it in /world\" does that.",
      table.concat(list, ", "))
  end
end

TP.OnStart(function()
  TP.On("CHAT_MSG_CHANNEL", Hear)
  TP.After(15, Remind)
end)
