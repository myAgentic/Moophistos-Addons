-- Moophisto's Tradesman Panel for Project Ebonhold: buying, selling, tomes, mail, gold and direct deals in one simple window.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
-- This file: settings, events, timers, money in words, and what is in the bags.

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local floor, max = math.floor, math.max
local format, gsub, match, reverse = string.format, string.gsub, string.match, string.reverse

-- The game reads the .toc only when it starts, and this file again with every /reload. So the number stands here, too, and an update that EbonForge puts in while the game is open counts right after the /reload.
-- publish/setver.py writes both of them.
TP.NUMBER = "2.1"
-- Which files belong to this version, the .toc has the same code, see Size.lua. When it hasn't, somebody has put an update with new files into the folder while the game was open, and the version that runs is
-- still the one that the .toc says.
TP.LIST = "322be779"
TP.VERSION = MooSize.Files(ADDON, "Moophisto's Tradesman Panel", TP.LIST) and TP.NUMBER or GetAddOnMetadata(ADDON, "Version")
TP.CAP = 2147483647                     -- the most copper that a character can carry: 214,748 gold
TP.COD = 100000000                      -- the most copper for a mail with cash on delivery: 10,000 gold
TP.OTHER = "EbonAPI"                    -- another addon with builds that many players have, by the name that it has in the game. See Builds.lua and Updates.lua.

local GOLD = 10000

-- What gold is worth on this server: an hour of farming brings 1,000 to 2,000 gold, just from what vendors pay. What costs less than LITTLE is
-- nearly given away. All pages go by these two.
TP.HOUR, TP.LITTLE = 1500 * GOLD, 50 * GOLD

-- Settings. What isn't in the saved ones comes from here.

local DEFAULTS = {
  first = true,                         -- at an auctioneer this panel comes first
  house = true,                         -- this panel opens with the auction house, if you own the Toolbelt's one
  tips = true,                          -- prices in tooltips
  keep = 1000,                          -- gold that stays on a character
  deposit = false,                      -- put the rest into the Warband bank whenever a bank opens
  fill = false,                         -- get gold from there when there is less than that, or less than fillat when that's a number
  piggyasked = false,                   -- at the first bank one line asks whether gold should go away by itself, see PiggyAsk.lua
  shut = false,                         -- close a bank that you've opened yourself after that
  anywhere = false,                     -- with the Toolbelt's bank: also after collecting mail
  grey = true,                          -- sell gray items whenever a vendor opens
  junk = false,                         -- and known tomes that aren't worth an auction
  autosell = true,                      -- what's on the auto-sell list goes by itself, see AutoList.lua
  returns = false,                      -- things from expired auctions go to a vendor by themselves, see Returns.lua
  returnsall = false,                   -- also those that you keep or that are protected
  returnsdear = 100,                    -- but not when others pay more gold than this for them. 0: that doesn't matter
  autotrash = true,                     -- what's on the list of Moo Delete goes as soon as it's in the bags, see Trash.lua
  offernew = true,                      -- a small window offers to delete loot and expired auctions that no vendor pays for, see Excess.lua
  offermuch = true,                     -- and to sell or delete what there's far too much of, over the bags and all banks:
  muchstacks = 10,                      -- more than so many full stacks of one thing
  dustask = true,                       -- a small window asks for a click when there's something to disenchant
  autoaffix = true,                     -- but nothing with an affix of rank V
  autobetter = true,                    -- and nothing that's better than what one wears
  autodear = true,                      -- and nothing that brings a lot more at the auction house
  tomes = 25,                           -- those are the ones that bring less than this many gold
  spare = true,                         -- keep tomes that another character of yours could learn
  pending = true,                       -- throw away the auction house's "sale pending" notes
  moneyfrom = 50,                       -- MooMoney asks about things that bring at least so much gold at the auction house, see MooMoney.lua
  moneyfight = true,                    -- also during a fight
  moneymine = true,                     -- and only about what's been picked up since it began
  moneymail = true,                     -- it fetches new mail
  moneygold = true,                     -- but only the gold in it
  moneyto = "warband",                  -- where things to keep go: "warband", "bank" or "guild"
  moneyroom = 6,                        -- they go there when fewer places in the bags are free
  hours = 2,                            -- how long auctions run: 1, 2 or 3 for 12, 24 or 48 hours
  way = "cod",                          -- how you like to trade: "cod" or "meet"
  button = true,                        -- button at the minimap
  cow = true,                           -- the lines in the background of the window, like on a map. It used to be a cow.
  light = false,                        -- the light look. With Bull Necessities by Moophisto that one decides, see TP.SetLight.
  textsize = 100,                       -- how large the words are, in percent, see UI.TextSize
  face = true,                          -- Moophisto on top of the window
  guide = true,                         -- somebody new: a golden dot on "Walkthrough", see TP.ShowDot in Walk.lua
  offered = {},                         -- walkthrough -> how often its page was opened with that dot, or true when it's gone for good
  walked = {},                          -- the walkthroughs that you've been through
  places = {},                          -- where you've put the windows: name -> { x, y }, and their size
  draw = true,                          -- get missing gold out of the Warband bank when something is bought
  peernews = true,                      -- the chat says when somebody on the player market wants what you have, or sells what you want
  peerask = true,                       -- a lasso for a tome asks whether other players should see a request for it, too
  all = true,                           -- a new offer or service is one of all of your characters, not only of the one that you play
  role = "d",                           -- what you play in a run: "d" damage, "h" healer or "t" tank, see Runs.lua
  mine = false,                         -- the page Buy only shows what this character can use
  sellall = false,                      -- on the page Sell everything has a tick from the start, see SellAll.lua
  raw = false,                          -- and raw materials, too
  why = true,                           -- tooltips say what's protected and why, and what nothing needs, see Why.lua
  yours = true,                         -- what comes by mail or from a vendor isn't vendored by itself
  makeparts = true,                     -- Professions: parts that are missing are made out of what you have, or when that's cheaper than buying them, see Plan.lua
  queueview = "steps",                  -- what's next to the queue: "steps", or "mats" for all materials in one list
  allturns = true,                      -- quest items: for all turn-ins of the day, and for the profession contracts on the board that you haven't taken yet
  wholeonly = true,                     -- and only buys them when there are enough for a whole turn-in
  questoffer = true,                    -- a small window offers what your contracts want when the auction house opens, see Basket.lua
  byamount = true,                      -- things that call board contracts ask for go up for sale in exactly the amount that they want, see Asks.lua
  soldshare = true,                     -- once per login the others hear what you've sold in the last 48 hours, and you see what things really sell for, see Sold.lua
  cheap = 0,                            -- what sells for less than so much gold at the auction house goes to the vendor by itself, see Cheap.lua. 0: nothing.
  least = 15,                           -- what's sold like that has to bring so many percent more than a vendor pays, after the fee
  scan = true,                          -- scan everything by itself when prices are missing, where that's a matter of seconds
  offline = true,                       -- the lists also show offers and requests of players who are offline, see Held.lua
  terms = 1,                            -- the version of the terms for trading DP that you've agreed to, see Kin.lua
  post = true,                          -- at a mailbox the page Mail opens, and the game's own window stays shut
  mailout = true,                       -- and that in a window of its own, next to everything else
  where = true,                         -- tooltips say where you have more of a thing
  onebag = true,                        -- One bag comes up at a bank, in the place of the game's window, see PageBag.lua
  bagkey = false,                       -- and with the key for your bags, see OneBag.lua
  piggytab = "gold",                    -- the view of Moo's Piggy Bank that was open last: "banks", "gold" or "find"
  match = false,                        -- and what's in a bank already goes to the rest of it by itself
  bulk = false,                         -- the Warband bank is filled by itself whenever a bank opens, see Bulk.lua
  sorthome = true,                      -- what "Tidy up" does: ore into a mining bag and so on, in whichever bank that is, see Sort.lua
  sortfull = true,                      -- half-full stacks go together
  sortkind = true,                      -- one kind next to each other
  sortmine = false,                     -- also what's in your own bags
  bulktomes = true,                     -- with tomes that another character still needs
  bulkown = true,                       -- with Ebonhold's own items
  bulkgoods = true,                     -- and with materials for profession contracts
  bulkmost = 0,                         -- but only until so many of each lie in there, 0: as many as there are
  trade = false,                        -- profession contracts put what they want into the queue, see Crafts.lua
  ready = false,                        -- at the first vendor it has asked whether it may sell gray things by itself
}

-- What you offer belongs to your whole account. post.only: the name of the one character that offers it, or nil for all of them. Is it on the list while you play this one?
function TP.Offered(post)
  return post ~= nil and post.on and (not post.only or post.only == TP.name) and TP.IsPublic(post) and true or false
end

-- where it's offered from, in words
function TP.OfferedFrom(post)
  return not post.only and "on the list with whichever of your characters you play" or post.only == TP.name and format("on the list only while you play %s", post.only)
    or format("only offered while you play %s, so nobody sees it now", post.only)
end

-- seconds since the last one of your characters has left the game
function TP.Away()
  local last = 0

  for _, person in pairs(TP.realm.people) do
    last = max(last, type(person) == "table" and tonumber(person.left) or 0)
  end

  return time() - last
end

local failed = {}

-- An error in one part must not stop the others, and the game should still show it. The way to an error is only there as long as it's happening, so Report.lua looks at it right then. The game's xpcall can't hand
-- anything on, that's what the hand is for.
local task, many, hand = nil, 0, {}

local function Go()
  return task(unpack(hand, 1, many))
end

local function Safe(run, ...)
  task, many = run, select("#", ...)

  for index = 1, many do
    hand[index] = (select(index, ...))
  end

  local ok, problem = xpcall(Go, MooHerd and MooHerd.Catch or tostring)

  if not ok and MooHerd then
    MooHerd:Trouble("T", problem)
  end

  if not ok and not failed[problem] then
    failed[problem] = true
    geterrorhandler()(problem)
  end

  return ok
end

TP.Safe = Safe

-- What's done, for a report: "page tomes", "click Sort it"
function TP.Step(what, name)
  if MooHerd and MooHerd.Step and type(name) == "string" and name ~= "" then
    MooHerd:Step(what .. " " .. name)
  end
end

-- A whisper that's ready to go out, and you only have to send it: in Moo Chat when Bull Necessities by Moophisto is there and its key for writing is on, or else in the game's own line.
function TP.Whisper(name, text)
  local suite = _G.BullNecessities

  if type(suite) == "table" and type(suite.Whisper) == "function" and suite.Whisper(name, text or "") == true then
    return
  end

  ChatFrame_OpenChat(format("/w %s %s", name, text or ""))
end

function TP.Say(text, ...)
  DEFAULT_CHAT_FRAME:AddMessage("|cffffb347[Moophisto's Tradesman Panel]|r " .. (select("#", ...) > 0 and format(text, ...) or text))
end

-- Events

local frame = CreateFrame("Frame")
local handlers = {}

function TP.On(event, run)
  if not handlers[event] then
    handlers[event] = {}
    frame:RegisterEvent(event)
  end

  handlers[event][#handlers[event] + 1] = run
end

-- Before the login there are no settings and no character yet, and the game sends some events that early, like the one about the keys (a player's report). Only these two are meant then.
local EARLY = { ADDON_LOADED = true, PLAYER_LOGIN = true }

frame:SetScript("OnEvent", function(_, event, ...)
  if not TP.me and not EARLY[event] then
    return
  end

  for _, run in ipairs(handlers[event]) do
    Safe(run, ...)
  end
end)

-- Timers

local timers = {}

function TP.After(seconds, run)
  local timer = { at = GetTime() + seconds, run = run }

  timers[#timers + 1] = timer

  return timer
end

frame:SetScript("OnUpdate", function()
  local now, due = GetTime(), nil

  for index = #timers, 1, -1 do
    local timer = timers[index]

    if not timer.run then
      table.remove(timers, index)
    elseif timer.at <= now then
      table.remove(timers, index)
      due = due or {}
      due[#due + 1] = timer
    end
  end

  if due then
    table.sort(due, function(a, b) return a.at < b.at end)

    for _, timer in ipairs(due) do
      if timer.run then
        Safe(timer.run)
      end
    end
  end
end)

-- Other files call this when something that the window shows has changed. Window.lua puts something real here.
function TP.Changed()
end

-- A number that goes up when the bags, prices or choices change, so that lists are only made again when they have to be
TP.turn = 0

function TP.Turn()
  TP.turn = TP.turn + 1
  TP.Changed()
end

-- The same for what the bags say. While you loot that comes many times a second, so the windows take a little more time for it. Window.lua puts something real here, too.
function TP.BagsChanged()
end

-- What gets saved

local function Under(parent, name)
  if type(parent[name]) ~= "table" then
    parent[name] = {}
  end

  return parent[name]
end

-- the builds that a character has noted down, see Builds.lua: only what looks like one
local function CleanBuilds(person, name)
  local good = {}

  for _, one in ipairs(type(person[name]) == "table" and person[name] or {}) do
    if type(one) == "table" and type(one.name) == "string" and type(one.items) == "table" then
      good[#good + 1] = one
    end
  end

  person[name] = good
end

function TP.Load()
  if type(TradesmanPanelDB) ~= "table" then
    TradesmanPanelDB = {}
  end

  local db = TradesmanPanelDB

  -- every realm has its own auction house, its own gold and its own characters
  local realm = Under(Under(db, "realms"), GetRealmName())
  local who = UnitName("player")
  local new, people, realms = type(Under(realm, "people")[who]) ~= "table", {}, {}
  local me = Under(realm.people, who)

  for _, one in pairs(db.realms) do
    if type(one) == "table" then
      local there = {}

      for _, person in pairs(type(one.people) == "table" and one.people or {}) do
        if type(person) == "table" then
          people[#people + 1] = person
          -- who has only just come doesn't make it a realm that was played on
          there[#there + 1] = not (new and person == me) and person or nil
        end
      end

      realms[#realms + 1] = { one, there }
    end
  end

  TP.opt = TP.Same.Open({ db = db, me = me, new = new, people = people, realm = realm, realms = realms })

  for name, value in pairs(DEFAULTS) do
    if type(TP.opt[name]) ~= type(value) then
      TP.opt[name] = value
    end
  end

  -- Version 1.1, once: a tome that you know is junk below 25 gold, for whoever has never touched the old limit. And missing gold comes out of the
  -- Warband bank when you buy something, unless you switch that off again.
  if (db.since or 0) < 3 then
    TP.opt.tomes = (TP.opt.tomes == 5 or not db.since and TP.opt.tomes == 50) and DEFAULTS.tomes or TP.opt.tomes
    TP.opt.draw = true
  end

  -- Up to version 1.5.2 every logout wrote down 0 gold for a character. Those aren't true, so they're unknown until the next login with that one.
  if (db.since or 0) < 4 then
    for _, realm in pairs(Under(db, "realms")) do
      for _, person in pairs(type(realm) == "table" and type(realm.people) == "table" and realm.people or {}) do
        if type(person) == "table" and person.money == 0 then
          person.money = nil
        end
      end
    end
  end

  -- Version 1.5.5, once: 15% more than a vendor pays instead of 10%, for whoever has never touched that number
  if (db.since or 0) < 5 and TP.opt.least == 10 then
    TP.opt.least = DEFAULTS.least
  end

  db.since = 5

  for _, name in ipairs({ "prices", "sold", "people", "asked", "recent", "warband", "contracts", "wares",
    "reviews", "kin", "looks", "binds", "held", "later", "mosts" }) do
    Under(realm, name)
  end

  -- the last scan: when it was, and since when nothing was missing
  local scan = realm.scan

  if type(scan) ~= "table" or type(scan.when) ~= "number" then
    realm.scan = nil
  else
    scan.whole, scan.full = tonumber(scan.whole), tonumber(scan.full)
  end

  TP.realm = realm

  local _, class = UnitClass("player")

  me.class, me.level, me.side = class, UnitLevel("player"), UnitFactionGroup("player")
  Under(me, "tomes")
  Under(me, "wished")                   -- tomes that you've put on the wishlist yourself: item -> true
  Under(me, "unwished")                 -- those that you've taken off, so that no build brings them back
  Under(me, "follow")                   -- builds that you've ticked or unticked: id -> true or false
  Under(me, "lasso")                    -- item -> the most copper that Lasso Tome may pay for it
  Under(me, "wares")                    -- the same for quest items: name -> { most copper for one, how many to buy, how many it has got }

  for item, copper in pairs(me.lasso) do
    if type(item) ~= "number" or type(copper) ~= "number" or copper < 1 then
      me.lasso[item] = nil
    end
  end

  Under(Under(realm, "market"), "services")       -- your posts on the services list, see Services.lua. market.dp and market.want are your posts on the DP market. All of your characters share them.
  Under(me, "goods")                    -- your posts on the player market, see Peers.lua
  Under(me, "orders")                   -- your orders on the DP market, see Orders.lua
  Under(realm, "jobs")                  -- the numbers of the quests that are profession contracts: id -> true
  Under(realm, "wants")                 -- what profession contracts have ever asked for: name -> true
  Under(realm, "amounts")               -- and how many of it: name -> { [amount] = day }, see Asks.lua
  Under(realm, "toldamounts")           -- the same from other players: item -> { [amount] = how many have said it }

  -- Up to 1.5.8 the end of the board's sentence was a part of the names.
  for _, list in ipairs({ realm.wants, realm.amounts }) do
    local wrong = {}

    for name in pairs(list) do
      if type(name) == "string" and string.find(name, " to the ", 1, true) then
        wrong[#wrong + 1] = name
      end
    end

    for _, name in ipairs(wrong) do
      local right = TP.Asked(name)

      list[right], list[name] = list[right] or list[name], nil
    end
  end

  -- Up to 1.2 those names stood in the list of the direct deals, which broke every page of the panel. They move over once.
  for key, deal in pairs(realm.asked) do
    if type(deal) ~= "table" then
      realm.wants[key], realm.asked[key] = true, nil
    end
  end

  Under(me, "find")                     -- tomes that you look for yourself: item -> { since, tries }, see Find.lua
  Under(me, "track")                    -- reagents that you farm: item -> { since, goal, name }, see Reagents.lua
  Under(me, "coming")                   -- what you've bought and what is still in the mailbox, see Contracts.lua

  for name, ware in pairs(me.wares) do
    if type(name) ~= "string" or type(ware) ~= "table" or type(ware.most) ~= "number" or type(ware.want) ~= "number"
      or type(ware.got) ~= "number" then
      me.wares[name] = nil
    end
  end

  -- the offers of a lasso that you've said no to: item or name -> { unit, buyout } each
  Under(me, "noes")

  for id, list in pairs(me.noes) do
    local good = {}

    for _, no in ipairs((me.lasso[id] or me.wares[id]) and type(list) == "table" and list or {}) do
      if type(no) == "table" and type(no.unit) == "number" and type(no.buyout) == "number" then
        good[#good + 1] = no
      end
    end

    me.noes[id] = good[1] and good or nil
  end

  for name, one in pairs(me.coming) do
    if type(name) ~= "string" or type(one) ~= "table" or type(one.count) ~= "number" or type(one.from) ~= "number"
      or type(one.when) ~= "number" then
      me.coming[name] = nil
    end
  end

  -- imports: builds from a code, { name, class, items }. journal: the wishlists in the Echo journal, for the times when you're on another
  -- character.
  for name, person in pairs(realm.people) do
    if type(person) == "table" then
      CleanBuilds(person, "imports")
      CleanBuilds(person, "journal")
    else
      realm.people[name] = nil
    end
  end

  -- the first test version called these wishes stars
  for item in pairs(type(me.stars) == "table" and me.stars or {}) do
    me.wished[item] = true
  end

  me.stars = nil

  -- in the test versions a tome from a code only had the name of its build
  local builds = {}

  for item, name in pairs(me.wished) do
    if type(name) == "string" then
      builds[name] = builds[name] or {}
      builds[name][#builds[name] + 1], me.wished[item] = item, true
    end
  end

  for name, items in pairs(builds) do
    for _, item in ipairs(items) do
      me.wished[item] = nil
    end

    me.imports[#me.imports + 1] = { name = name, class = class, items = items }
  end

  TP.me, TP.name = me, who
end

-- Money in words. TP.Money rounds big sums to what matters, TP.Exact doesn't.

local COINS = { { GOLD, "|cffffd700g|r" }, { 100, "|cffc7c7cfs|r" }, { 1, "|cffeda55fc|r" } }

function TP.Number(number)
  local text = reverse(gsub(reverse(tostring(floor(number + 0.5))), "(%d%d%d)", "%1,"))

  return (gsub(text, "^,", ""))
end

local function Coins(copper, most)
  local text, used, rest = "", 0, copper

  for _, coin in ipairs(COINS) do
    local count = floor(rest / coin[1])

    rest = rest - count * coin[1]

    if used > 0 or count > 0 then
      used = used + 1

      if count > 0 then
        text = text .. (text ~= "" and " " or "") .. TP.Number(count) .. coin[2]
      end
    end

    if used >= most then
      break
    end
  end

  return text ~= "" and text or "0" .. COINS[3][2]
end

function TP.Exact(copper)
  copper = floor((copper or 0) + 0.5)

  return copper < 0 and "-" .. Coins(-copper, 3) or Coins(copper, 3)
end

function TP.Money(copper)
  copper = floor((copper or 0) + 0.5)

  if copper < 0 then
    return "-" .. TP.Money(-copper)
  elseif copper >= 100 * GOLD then
    return Coins(floor(copper / GOLD + 0.5) * GOLD, 1)
  elseif copper >= GOLD then
    return Coins(floor(copper / 100 + 0.5) * 100, 2)
  end

  return Coins(copper, 2)
end

-- without colors, for texts that have a color of their own
function TP.Coins(copper)
  return (gsub(TP.Money(copper), "|c%x%x%x%x%x%x%x%x(%a)|r", "%1"))
end

function TP.Plural(count, word, words)
  return format("%s %s", TP.Number(count), count == 1 and word or words or word .. "s")
end

function TP.Ago(when)
  local seconds = max(0, time() - (when or 0))

  if seconds < 90 then
    return "just now"
  elseif seconds < 5400 then
    return format("%d min ago", floor(seconds / 60 + 0.5))
  elseif seconds < 129600 then
    return TP.Plural(floor(seconds / 3600 + 0.5), "hour") .. " ago"
  end

  return TP.Plural(floor(seconds / 86400 + 0.5), "day") .. " ago"
end

-- Items. A key is the item's number. An affix of rank V makes another thing out of it, so then its number follows after a ":". All other
-- endings are left out, see Affixes.lua. The second return is the key for the price of the V, if there's one on it, and the third one is true
-- when it has an ending that the game has given it by chance, see Stats.lua.

function TP.Key(link)
  if type(link) ~= "string" then
    return nil
  end

  local id, suffix = match(link, "item:(%d+):%-?%d*:%-?%d*:%-?%d*:%-?%d*:%-?%d*:(%-?%d+)")

  if not id or suffix == "0" then
    return id or match(link, "item:(%d+)")
  elseif TP.LowAffix(tonumber(suffix), link) then
    return id, nil, not TP.IsAffix(tonumber(suffix))
  end

  return id .. ":" .. suffix, TP.ReadAffix(tonumber(suffix), link), false
end

function TP.Id(key)
  return tonumber(match(key or "", "^%d+"))
end

-- a text that GetItemInfo and tooltips take
function TP.Link(key)
  return format("item:%d:0:0:0:0:0:%s", TP.Id(key), match(key, ":(%-?%d+)$") or "0")
end

function TP.Vendor(link)
  return select(11, GetItemInfo(link)) or 0
end

-- a tooltip that nobody sees, for what the game only tells in a tooltip
local reader

local function Reader()
  reader = reader or CreateFrame("GameTooltip", "TradesmanPanelReader", nil, "GameTooltipTemplate")
  reader:SetOwner(WorldFrame, "ANCHOR_NONE")
  reader:ClearLines()

  return reader
end

-- the lines at the left of an item's tooltip, for a link
function TP.ReadTip(link)
  local lines = {}

  Reader():SetHyperlink(link)

  for index = 1, reader:NumLines() do
    local line = _G["TradesmanPanelReaderTextLeft" .. index]

    lines[index] = line and line:GetText() or ""
  end

  reader:Hide()

  return lines
end

-- What the game has never seen has no picture yet. The server tells about an item as soon as a tooltip wants to show it, so the hidden one
-- asks: for each item once, and one after the other.
local asked, waiting, asking = {}, {}, false

local function AskNext()
  local id = table.remove(waiting, 1)

  asking = id ~= nil

  if id then
    Reader():SetHyperlink("item:" .. id)
    reader:Hide()
    TP.After(0.3, AskNext)
  end

  TP.Changed()
end

-- asks the server for an item that the game doesn't know yet, once
function TP.AskFor(id)
  if not asked[id] and not GetItemInfo(id) then
    asked[id] = true
    waiting[#waiting + 1] = id

    if not asking then
      asking = true
      TP.After(0, AskNext)
    end
  end
end

-- The picture of an item, straight from the game. item: its number or its key. nil as long as the game doesn't know it.
function TP.Icon(item)
  local id = tonumber(item) or TP.Id(item)
  local icon = id and GetItemIcon(id)

  if id and (not icon or match(icon, "QuestionMark")) then
    icon = select(10, GetItemInfo(id)) or nil
  end

  if id and not icon and not asked[id] then
    asked[id] = true
    waiting[#waiting + 1] = id

    if not asking then
      asking = true
      TP.After(0, AskNext)
    end
  end

  return icon
end

-- the same as a part of a text, to stand in front of a name
function TP.Picture(item, size)
  local icon = TP.Icon(item)

  return icon and format("|T%s:%d|t ", icon, size or 14) or ""
end

-- A name in the color of its quality. Blue and purple are a bit brighter than in the game, or they'd be hard to read on a cow.
local BRIGHT = { [3] = "|cff4fa3ff", [4] = "|cffc27bff" }

function TP.Colored(name, quality)
  local color = ITEM_QUALITY_COLORS[quality or 1]

  return (BRIGHT[quality] or color and color.hex or "|cffffffff") .. (name or "?") .. "|r"
end

-- What a tooltip says about an item in the bags, and the game has no function for: { bound, quest, conjured, opens, starts = a quest, red = this character can't use it }. "Binds to account" isn't one of them:
-- that only says what becomes of it later. When it's done, the game says "Account Bound".

local looks = {}                        -- bag -> place -> what it said, until something in that bag changes

local function Red(line)
  if not line or (line:GetText() or "") == "" then
    return false
  end

  local red, green, blue = line:GetTextColor()

  return red ~= nil and red > 0.95 and green < 0.2 and blue < 0.2
end

function TP.Look(bag, slot)
  local known = looks[bag] and looks[bag][slot]

  if known then
    return known
  end

  Reader():SetBagItem(bag, slot)

  local seen = {}
  local first = _G.TradesmanPanelReaderTextLeft1

  -- The server hasn't told the game about it yet, so nobody can say what it is. That isn't kept, or it would count as not soulbound and not for a quest for as long as it lies there.
  if reader:NumLines() == 0 or first and first:GetText() == RETRIEVING_ITEM_INFO then
    reader:Hide()

    return seen
  end

  for index = 2, reader:NumLines() do
    local line, other = _G["TradesmanPanelReaderTextLeft" .. index], _G["TradesmanPanelReaderTextRight" .. index]
    local text = line and line:GetText()

    -- what this character can't wear or use stands there in red, at the left or at the right
    seen.red = seen.red or Red(line) or Red(other) or nil

    if text then
      if text == ITEM_SOULBOUND or text == ITEM_ACCOUNTBOUND then
        seen.bound = true
      elseif text == ITEM_BIND_QUEST then
        seen.quest = true
      elseif text == ITEM_CONJURED then
        seen.conjured = true
      elseif text == ITEM_OPENABLE or text == LOCKED then
        seen.opens = true
      elseif text == ITEM_STARTS_QUEST then
        seen.starts = true
      end
    end
  end

  reader:Hide()
  looks[bag] = looks[bag] or {}
  looks[bag][slot] = seen

  return seen
end

local quests                            -- what quest items are called in this language

-- Does it belong to a quest? Many such things don't say "Quest Item" in their tooltip, Ebonhold's own ones above all. The game knows it all the same, by their kind.
function TP.ForQuest(bag, slot, link)
  if TP.Look(bag, slot).quest then
    return true
  end

  quests = quests or type(GetAuctionItemClasses) == "function" and select(12, GetAuctionItemClasses()) or "Quest"

  if link and select(6, GetItemInfo(link)) == quests then
    return true
  end

  return type(GetContainerItemQuestInfo) == "function" and GetContainerItemQuestInfo(bag, slot) and true or false
end

TP.On("BAG_UPDATE", function(bag)
  looks[bag] = nil
  TP.turn = TP.turn + 1
  TP.BagsChanged()
end)

-- everything in the bags: run(bag, slot, link, count, locked)
function TP.EachItem(run)
  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local link = GetContainerItemLink(bag, slot)

      if link then
        local _, count, locked = GetContainerItemInfo(bag, slot)

        run(bag, slot, link, count or 1, locked)
      end
    end
  end
end

-- Something in the bags that the game knows nothing about: no name, no item level, and its tooltip only says "Retrieving item information". The game asks the server for it by itself, but when that answer never
-- comes, it stays like this (a report with a picture of some boots). So after a moment the hidden tooltip asks again, with longer and longer breaks.
local GAPS = { 2, 4, 8, 15, 30, 60 }    -- seconds before each time. The last one goes on.
local STEP = 0.5                        -- seconds between two looks, and each one asks for one thing at most
local late, looking = {}, false         -- the item in a link -> { tries, at = when it's asked for again }

local function LookForLate()
  local now, here, came, ask = GetTime(), {}, false, nil

  TP.EachItem(function(_, _, link)
    local item = match(link, "item:[%-%d:]+")

    if item and not here[item] and not GetItemInfo(link) then
      local one = late[item] or { tries = 0, at = now + GAPS[1] }

      here[item], late[item] = one, one

      if one.at <= now and (not ask or one.at < here[ask].at) then
        ask = item
      end
    end
  end)

  for item in pairs(late) do
    if not here[item] then
      late[item], came = nil, came or GetItemInfo(item) ~= nil
    end
  end

  if ask then
    local one = here[ask]

    one.tries = one.tries + 1
    one.at = now + GAPS[math.min(one.tries + 1, #GAPS)]
    Reader():SetHyperlink(ask)
    reader:Hide()
  end

  -- what has just got its name counts for the lists from now on
  if came then
    looks = {}
    TP.Turn()
    TP.AutoSoon()
  end

  looking = false

  for _ in pairs(late) do
    TP.LateSoon()
    break
  end
end

function TP.LateSoon()
  if not looking then
    looking = true
    TP.After(STEP, LookForLate)
  end
end

-- how often the server has been asked again for the item in this link, or nil when the game knows it
function TP.Late(link)
  if GetItemInfo(link) then
    return nil
  end

  local one = late[match(link, "item:[%-%d:]+") or ""]

  return one and one.tries or 0
end

TP.On("BAG_UPDATE", TP.LateSoon)

-- free places for ordinary items
function TP.FreeSlots()
  local free = 0

  for bag = 0, 4 do
    local slots, family = GetContainerNumFreeSlots(bag)

    if slots and (family or 0) == 0 then
      free = free + slots
    end
  end

  return free
end

-- would this many of an item fit into the bags?
function TP.Fits(link, count)
  if TP.FreeSlots() > 0 then
    return true
  end

  local stack = select(8, GetItemInfo(link)) or 1
  local id, room = match(link, "item:(%d+)"), 0
  local family = GetItemFamily(link) or 0

  if stack > 1 then
    TP.EachItem(function(_, _, other, have)
      if match(other, "item:(%d+)") == id then
        room = room + stack - have
      end
    end)
  end

  if room >= count then
    return true
  elseif family ~= 0 then
    for bag = 1, 4 do
      local slots, kind = GetContainerNumFreeSlots(bag)

      if (slots or 0) > 0 and (kind or 0) ~= 0 and bit.band(kind, family) ~= 0 then
        return true
      end
    end
  end

  return false
end

-- the game's own messages as patterns, whatever language it is in: "%s has won" fits "(.+) has won"
function TP.Pattern(text)
  local pattern = gsub(text, "([%(%)%.%[%]%*%+%-%?%^%$])", "%%%1")

  pattern = gsub(pattern, "%%%d%%%$s", "(.+)")
  pattern = gsub(pattern, "%%s", "(.+)")
  pattern = gsub(pattern, "%%d", "(%%d+)")

  return "^" .. pattern .. "$"
end

-- Your gold

local function CountGold()
  if TP.me then
    TP.me.money, TP.me.seen = GetMoney(), time()
    TP.Changed()
  end
end

TP.On("PLAYER_MONEY", CountGold)
TP.On("PLAYER_ENTERING_WORLD", CountGold)
-- At a logout the game says 0 already. So what was counted last stays, or all other characters would look poor.
TP.On("PLAYER_LOGOUT", function()
  if TP.me then
    TP.me.seen = time()
    TP.Same.Close()
  end
end)

TP.On("PLAYER_LEVEL_UP", function(level)
  TP.me.level = tonumber(level) or UnitLevel("player")
end)

TP.On("PLAYER_LOGIN", function()
  TP.Load()
  CountGold()
  MooHerd:Join("T", "Moophisto's Tradesman Panel", TP.VERSION, Under(TradesmanPanelDB, "herd"), GetAddOnMetadata(ADDON, "X-Public"))
  MooRing:Join(Under(TradesmanPanelDB, "ring"))
  MooHerd.addons.T.other = TP.OTHER
  MooHerd:Note("T", TP.CraftTrail)

  -- the other files get going in the order of the list
  for _, start in ipairs(TP.starts) do
    Safe(start)
  end
end)

TP.starts = { TP.LateSoon }

function TP.OnStart(run)
  TP.starts[#TP.starts + 1] = run
end
