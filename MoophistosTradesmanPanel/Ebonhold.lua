-- What Ebonhold's own addon, ProjectEbonhold, knows: which parts of the Toolbelt you own, tomes, loot, open raids, your build and the
-- waystones. All of it is read from there while the game runs, so it is right after a patch, too. Without that addon this one still
-- trades, it just knows less.

local _, TP = ...

local find, format, gsub, lower, match = string.find, string.format, string.gsub, string.lower, string.match
local max = math.max

local OFFSET = 100000                   -- a tome's item number is its Echo's number plus this
local DALARAN = 310                     -- the number of its waystone
local AGAIN = 2.5                       -- seconds between two requests to the server, it doesn't like to be asked too often

local ALL = 1535                        -- all ten classes
local CLASS_BITS = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128,
  WARLOCK = 256, DRUID = 1024 }

local askedAt = -AGAIN

-- a part of ProjectEbonhold, or nil: Part("PerkService", "GetDiscoveredEchoes")
local function Part(...)
  local at = _G.ProjectEbonhold

  for index = 1, select("#", ...) do
    if type(at) ~= "table" then
      return nil
    end

    at = at[select(index, ...)]
  end

  return at
end

-- calls one of its functions; an error in there is not ours
local function Call(run, ...)
  if type(run) ~= "function" then
    return nil
  end

  local ok, a, b, c = pcall(run, ...)

  if ok then
    return a, b, c
  end
end

TP.Part, TP.Call = Part, Call

local function Soon()
  local now = GetTime()

  if now - askedAt < AGAIN then
    return false
  end

  askedAt = now

  return true
end

-- The Toolbelt. Its parts are sold in the shop, and the server says which ones this character has.

TP.BELT = {
  { "bank", "Bank", "INV_Misc_Bag_10_Blue", "OpenBank", "Put your gold away from anywhere.", 27, "Bank" },
  { "mail", "Mailbox", "INV_Letter_15", "OpenMailbox", "Collect your mail from anywhere.", 28, "Mailbox" },
  { "auction", "Auction house", "INV_Misc_Coin_17", "OpenAuctionHouse", "Buy and sell from anywhere.", 62, "Auctions" },
  { "vendor", "Vendor", "INV_Misc_Coin_02", "OpenMerchant", "Junk is sold from anywhere.", 29, "Vendor" },
  { "guildBank", "Guild bank", "INV_Misc_Bag_14", "OpenGuildBank", "Open the guild bank from anywhere.", 30, "Guild bank" },
  { "loot", "Scavenger's Eye", "INV_Misc_Eye_01", nil, "Loots the corpses around you.", 31, "Scavenger" },
  { "callboard", "Call board", "INV_Misc_Note_02", nil, "Take and turn in contracts from anywhere.", 41, "Call board" },
  { "anvil", "Affix anvil", "Trade_BlackSmithing", nil, "Work on affixes from anywhere.", 63, "Affix anvil" },
  { "forge", "Portable forge", "Spell_Fire_SelfDestruct", "PlaceForge", "A forge and an anvil wherever you are.", 64, "Forge" },
}

local function Belt()
  local service = Part("ToolbeltService")

  return type(service) == "table" and service or nil
end

-- true, false, or nil as long as the server hasn't said
function TP.Owns(what)
  local belt = Belt()
  local state = belt and Call(belt.GetState)

  if type(state) ~= "table" or not state.received or type(state.owned) ~= "table" then
    return nil
  end

  return state.owned[what] and true or false
end

-- The Toolbelt's vendor sells these items from anywhere, by their numbers, and nothing else. Returns false when it can't be asked.
function TP.SellIds(ids)
  local send, codes = Part("sendToServer"), Part("CS")

  if #ids == 0 or type(send) ~= "function" or type(codes) ~= "table" or not codes.REQUEST_TOOLBELT_SELL then
    return false
  end

  -- no qualities, no kinds, not everything: only what's named
  Call(send, codes.REQUEST_TOOLBELT_SELL, "q:0|t:0|all:0|never:|always:" .. table.concat(ids, ","))

  return true
end

-- what the game says when one of them has opened, and the window that belongs to it
local OPENS = { bank = { "BANKFRAME_OPENED", "BankFrame" }, mail = { "MAIL_SHOW", "MailFrame" }, auction = { "AUCTION_HOUSE_SHOW", "AuctionFrame" },
  vendor = { "MERCHANT_SHOW", "MerchantFrame" }, guildBank = { "GUILDBANKFRAME_OPENED", "GuildBankFrame" } }
local opened = {}

for what, one in pairs(OPENS) do
  TP.On(one[1], function() opened[what] = GetTime() end)
end

-- in how many seconds the Toolbelt can open the next thing
function TP.BeltRest()
  return math.max(0, AGAIN - (GetTime() - askedAt) + 0.1)
end

-- Opens a part of the Toolbelt. Returns false and why it didn't, and in how many seconds it can, when it's only too soon. alone: whoever calls this
-- notices it when nothing opens.
function TP.OpenPart(what, alone)
  for _, part in ipairs(TP.BELT) do
    if part[1] == what and part[4] then
      if not TP.Owns(what) then
        return false, format("You don't have the Toolbelt's %s. It's sold in Ebonhold's shop.", lower(part[2]))
      elseif UnitIsDeadOrGhost("player") then
        return false, "Not while you are dead."
      elseif not Soon() then
        return false, "One moment, you have just asked for something.", AGAIN - (GetTime() - askedAt) + 0.1
      end

      -- the forge stands on the ground, that's no window
      local asked, frame = GetTime(), OPENS[what] and _G[OPENS[what][2]]

      Call(Belt()[part[4]])

      if not alone and OPENS[what] and not (frame and frame:IsShown()) then
        TP.After(8, function()
          if (opened[what] or 0) < asked then
            TP.Tell(format("The %s didn't open. Try again in a moment.", lower(part[2])), true)
          end
        end)
      end

      return true
    end
  end

  return false, "That can't be opened from here."
end

-- Items that you've marked with an alt-click, so that Ebonhold writes "Always sold with junk" about them
function TP.SoldWithJunk(id)
  local db = _G.ProjectEbonholdDB
  local list = type(db) == "table" and type(db.scrap) == "table" and db.scrap.alwaysSell

  return type(list) == "table" and list[id] and true or false
end

-- Items that you have protected with an alt-click, for Ebonhold's own scrap button. This panel leaves them alone, too.
function TP.Protected(item)
  local scrap = type(_G.ProjectEbonholdDB) == "table" and _G.ProjectEbonholdDB.scrap
  local list = type(scrap) == "table" and scrap.neverSell

  return type(list) == "table" and list[tonumber(item) or 0] and true or false
end

-- Known tomes. The server sends the list, and every character keeps its own, so you can see from anywhere who knows what.

local function Known()
  local list = Call(Part("PerkService", "GetDiscoveredEchoes"))

  return type(list) == "table" and list or nil
end

function TP.SaveKnown()
  local list = Known()

  if not list or not next(list) or not TP.me then
    return false
  end

  local tomes, changed = TP.me.tomes, false

  for _, tome in ipairs(TP.Tomes()) do
    local known = list[tome.item - OFFSET] and true or nil

    if tomes[tome.item] ~= known then
      tomes[tome.item] = known
      changed = true

      -- A wish that has come true. It stays on its list, and counts for the progress.
      if known then
        TP.me.unwished[tome.item], TP.me.lasso[tome.item] = nil, nil
        -- and the request that came with the lasso goes, too
        TP.LassoPeer(tome.item)
      end
    end
  end

  if changed then
    TP.Turn()
  end

  return true
end

-- does this character know a tome? nil when that can't be told
function TP.Knows(item)
  local list = Known()

  if list and next(list) then
    return list[item - OFFSET] and true or false
  end

  return nil
end

-- The same as yes or no. Until the server has sent its list, the saved one counts.
function TP.Has(item)
  local known = TP.Knows(item)

  if known == nil then
    known = TP.me.tomes[item]
  end

  return known and true or false
end

-- your characters on this realm that know a tome, and those that could still learn it: two lists of names, this character first
function TP.WhoKnows(item)
  local yes, no = {}, {}
  local tome = TP.Tome(item)

  for name, person in pairs(TP.realm.people) do
    if next(person.tomes or {}) then
      if person.tomes[item] then
        yes[#yes + 1] = name
      elseif not tome or TP.Suits(tome, person.class) then
        no[#no + 1] = name
      end
    end
  end

  local function First(a, b)
    if (a == TP.name) ~= (b == TP.name) then
      return a == TP.name
    end

    return a < b
  end

  table.sort(yes, First)
  table.sort(no, First)

  return yes, no
end

-- Who could still learn a tome: this character, or another one if you want to keep tomes for them. nil when nobody could, and for
-- everything that isn't a tome.
function TP.Learner(item)
  if not TP.Tome(item) then
    return nil
  end

  local _, no = TP.WhoKnows(item)

  return (no[1] == TP.name or TP.opt.spare) and no[1] or nil
end

-- Tomes

local tomes, byItem

-- "Curse of the Plaguebringer - Epic"
local function CleanName(entry, echo)
  local name = type(entry.comment) == "string" and gsub(entry.comment, "%s+%-%s+%a+$", "") or nil

  return name and name ~= "" and name or GetSpellInfo(echo) or format("Echo %d", echo)
end

-- all tomes there are: { item, echo, name, quality, classes }, sorted by name
function TP.Tomes()
  local source = Part("PerkDatabase")

  if tomes and tomes.source == source or type(source) ~= "table" then
    return tomes or {}
  end

  tomes, byItem = { source = source }, {}

  for echo, entry in pairs(source) do
    if type(echo) == "number" and type(entry) == "table" and entry.isTome and not entry.disabled then
      local item = tonumber(entry.requiredSpell) or 0
      local tome = byItem[item]

      if item > 0 and not tome then
        tome = { item = item, echo = echo, classes = 0, quality = 0 }
        byItem[item] = tome
        tomes[#tomes + 1] = tome
      end

      if tome then
        -- some tomes unlock an Echo in several qualities. Ebonhold counts them from 0 for common, the game from 1.
        tome.quality = math.max(tome.quality, (tonumber(entry.quality) or 0) + 1)
        tome.classes = bit.bor(tome.classes, tonumber(entry.classMask) or ALL)

        if echo == item - OFFSET or not tome.name then
          tome.echo, tome.name = echo, CleanName(entry, echo)
        end
      end
    end
  end

  -- a few are in there that no class can use
  for index = #tomes, 1, -1 do
    if tomes[index].classes == 0 then
      byItem[tomes[index].item] = nil
      table.remove(tomes, index)
    end
  end

  table.sort(tomes, function(a, b)
    if a.name ~= b.name then
      return a.name < b.name
    end

    return a.item < b.item
  end)

  return tomes
end

function TP.Tome(item)
  TP.Tomes()

  return byItem and byItem[tonumber(item) or 0] or nil
end

-- Does a tome bind to whoever picks it up? Then nobody can sell one, and nobody can buy one. Only its tooltip says so, and that's read as soon as the game knows the tome. true, false, or nil for
-- "nobody knows yet". One that has been seen for sale can't be like that.
local BOUND = { [301492] = true }       -- Prismatic Beams, known before its tooltip is

-- quiet: only what's known already, without asking the server
function TP.Binds(item, quiet)
  local known, price = TP.realm.binds[item], TP.Price(tostring(item))

  if price and price.count > 0 then
    return false
  elseif known == nil and GetItemInfo(item) then
    known = false

    for index, text in ipairs(TP.ReadTip("item:" .. item)) do
      known = known or index > 1 and index < 7 and text == ITEM_BIND_ON_PICKUP
    end

    TP.realm.binds[item] = known

    -- a lasso that's out for one never catches anything
    if known and TP.me.lasso[item] then
      TP.SetLasso(item, nil, true)
      TP.LassoPeer(item)
      TP.Say("The lasso for %s is off. That tome binds when it's picked up, so nobody can sell one.", TP.Tome(item) and TP.Tome(item).name or "a tome")
    end
  elseif known == nil then
    known = BOUND[item]

    if not quiet then
      TP.AskFor(item)
    end
  end

  return known
end

-- can a class use the Echo of a tome?
function TP.Suits(tome, class)
  local one = CLASS_BITS[class or ""]

  return not one or bit.band(tome.classes, one) > 0
end

-- Loot, from Ebonhold's Adventure Journal: what every boss drops, how often, and which raids are open

local loot

-- the realm's stage: raids of a later one aren't open yet. nil until the server has said it.
function TP.Release()
  return tonumber((Call(Part("RaidFinder", "GetRelease"))))
end

-- How often something drops: the chance in percent on Normal, the best one on any Torment, and as a text. A drop is one value, or one for
-- Normal and each Torment. A value is a chance, or a text like "x2-6" or "30% x2".
local function Chance(drop)
  local function Read(value)
    if type(value) == "number" then
      return value
    elseif type(value) == "string" then
      return tonumber(match(value, "^([%d%.]+)%%")) or 100
    end
  end

  if type(drop) ~= "table" then
    return Read(drop) or 0, Read(drop) or 0
  end

  local best = 0

  for _, value in pairs(drop) do
    best = math.max(best, Read(value) or 0)
  end

  return Read(drop[1]) or 0, best
end

local function LoadLoot()
  local data = Part("JournalData")

  if loot and loot.source == data or type(data) ~= "table" then
    return loot
  end

  loot = { source = data, items = {} }

  for _, kind in ipairs({ "raids", "dungeons" }) do
    for _, place in ipairs(type(data[kind]) == "table" and data[kind] or {}) do
      for _, boss in ipairs(type(place.bosses) == "table" and place.bosses or {}) do
        for _, row in ipairs(type(boss.loot) == "table" and boss.loot or {}) do
          local normal, best = Chance(row[2])
          local list = loot.items[row[1]]

          if not list then
            list = {}
            loot.items[row[1]] = list
          end

          -- "Hellfire Citadel: The Shattered Halls" is long, and everybody calls it by its own name
          list[#list + 1] = { boss = boss.name, place = gsub(place.name or "?", "^[^:]+: ", ""), raid = kind == "raids", release = tonumber(place.release),
            normal = normal, best = best }
        end
      end
    end
  end

  for _, list in pairs(loot.items) do
    table.sort(list, function(a, b) return a.best > b.best end)
  end

  return loot
end

-- who drops an item: { boss, place, raid, release, normal, best }, the best chance first
function TP.Drops(item)
  local all = LoadLoot()

  return all and all.items[tonumber(item) or 0] or {}
end

-- is a raid open yet? nil when the server hasn't said
function TP.IsOpen(drop)
  local now = TP.Release()

  if not drop.raid or not drop.release then
    return true
  elseif not now then
    return nil
  end

  return drop.release <= now
end

-- "8.7%" or "every time"
function TP.Often(drop)
  local best = drop.best

  if best >= 99.5 then
    return "every time"
  end

  return format(best < 10 and "%.1f%%" or "%d%%", best) .. " of the time"
end

-- What it takes to get it yourself: how many runs that is on average, and what farming would bring you in the same time. Whoever buys it pays for
-- not having to go there.
local RAID, DUNGEON = 1, 1 / 3          -- hours until its boss is dead

function TP.Effort(drop)
  local runs = 100 / math.max(drop.best, 0.1)

  return runs, runs * (drop.raid and RAID or DUNGEON) * TP.HOUR
end

-- "one run", or "about 100 runs"
function TP.Runs(drop)
  local runs = math.floor(TP.Effort(drop) + 0.5)

  return runs < 2 and "one run" or format("about %s", TP.Plural(runs, "run"))
end

-- what Ebonhold says about a tome that some kind of enemy drops: "Can be found on Mage-type enemies", or nil
function TP.DropHint(item)
  local hint = Part("PerkDropSources", (tonumber(item) or 0) - OFFSET)

  return type(hint) == "string" and hint ~= "" and hint or nil
end

-- where a tome comes from, in a few words: "1% from Jammal'an the Prophet, Sunken Temple"
function TP.Source(item)
  local _, best = TP.Worth(item)
  local hint = Part("PerkDropSources", (tonumber(item) or 0) - OFFSET)

  if best then
    local others = #TP.Drops(item) - 1

    return format("%s from %s, %s%s%s", best.best >= 99.5 and "100%" or (gsub(format(best.best < 10 and "%.1f%%" or "%d%%", best.best), "%.0%%", "%%")),
      best.boss, best.place, others > 0 and format(", +%d more", others) or "", TP.IsOpen(best) == false
      and ", not open yet" or "")
  elseif type(hint) == "string" and hint ~= "" then
    return format("From %s, nobody knows how often", (gsub(hint, "^Can be found on ", "")))
  end

  return "Nobody has written down yet where it drops"
end

-- What a tome is really worth, in four kinds:
--   "soon"  its boss drops it (nearly) every time, but that raid isn't open yet
--   "easy"  its boss drops it (nearly) every time, and you can go there today
--   "rare"  a boss drops it now and then
--   "world" some kind of enemy drops it
-- Also returns the best place to get it, and a line about that.
function TP.Worth(item)
  local drops = TP.Drops(item)
  local best = drops[1]
  local hint = Part("PerkDropSources", (tonumber(item) or 0) - OFFSET)

  -- a place that is open beats one that isn't
  for _, drop in ipairs(drops) do
    if TP.IsOpen(drop) and drop.best >= 30 then
      best = drop
      break
    end
  end

  if best and best.best >= 30 then
    local open = TP.IsOpen(best)

    if open == false then
      return "soon", best, format("You pay for having it early: %s drops it %s, once %s opens (stage %d, now it's %d).", best.boss, TP.Often(best), best.place,
        best.release, TP.Release())
    end

    return "easy", best, format("You pay for convenience: %s in %s drops it %s. That's %s.", best.boss, best.place, TP.Often(best), TP.Runs(best))
  elseif best then
    return "rare", best, format("You pay for convenience: %s in %s drops it %s. That's %s.%s", best.boss, best.place, TP.Often(best), TP.Runs(best),
      type(hint) == "string" and " " .. hint .. ", too." or "")
  end

  return "world", nil, type(hint) == "string" and hint ~= "" and format("You pay for convenience: %s, and nobody knows how often.",
    (gsub(hint, "^Can be found on ", "it drops from "))) or "Nobody has written down yet where it drops."
end

-- The call board. Its contracts are ordinary quests once you've taken them.

local PROFESSION = 4                    -- the board's number for contracts of the professions
local boardAt

-- Asks the server for the board, if it hasn't sent it yet, or not for some minutes. It waits for the Toolbelt, but the Toolbelt never waits for this: a click on one of its tools right after the auction
-- house has opened has to work.
function TP.AskBoard()
  local request = Part("Callboard", "Request")

  if type(request) == "function" and (not boardAt or GetTime() - boardAt > 300) and GetTime() - askedAt >= AGAIN then
    boardAt = GetTime()
    Call(request)
  end
end

-- What the board has today, by the number of the quest: { title, cadence: 0 daily, 1 weekly, 2 once, profession, copper: what it pays,
-- taken, done }. nil as long as the server hasn't sent it. The numbers are remembered, so a contract in the log is known as one later, too.
-- "Dragonbreath Chili to the Call Board" is "Dragonbreath Chili"
function TP.Asked(words)
  return (gsub(words, " to the .+$", ""))
end

-- done() comes whenever the server has sent the board
function TP.OnBoard(done)
  local listen = Part("Callboard", "OnChanged")

  if type(listen) == "function" then
    Call(listen, function(what)
      if what == "board" then
        done()
      end
    end)
  end
end

function TP.Board()
  local quests = Part("Callboard", "board", "quests")

  if type(quests) ~= "table" then
    return nil
  end

  local board = {}

  for _, one in ipairs(quests) do
    local id = type(one) == "table" and tonumber(one.questId)

    if id then
      local cadence, state = tonumber(one.cadence) or 0, tonumber(one.state) or 0

      -- left: how many more times it can be turned in until the day or the week is over, with the one that you're at
      board[id] = { title = tostring(one.title or ""), cadence = cadence, profession = one.category == PROFESSION,
        copper = tonumber(one.copper) or 0, taken = state == 1 or state == 2, done = state == 3, left = max(0, (tonumber(one.max) or 1) - (tonumber(one.done) or 0)) }
      TP.realm.contracts[id] = cadence
      TP.realm.jobs[id] = one.category == PROFESSION or nil

      -- "Deliver 10 Dragonbreath Chili to the Call Board.": what profession contracts have ever asked for, see Bulk.lua. The item that the board sends along is what it pays.
      local amount, asks = match(one.category == PROFESSION and tostring(one.objectives or "") or "", "^%S+ (%d+) (.-)%.?%s*$")

      if asks and asks ~= "" then
        asks = TP.Asked(asks)
        board[id].asks, board[id].amount = asks, tonumber(amount)
        TP.realm.wants[asks] = true
        TP.LearnAmount(asks, amount)
      end
    end
  end

  return board
end

-- To Dalaran, to meet somebody. It's the same request as a click on that waystone on the world map.
function TP.GoToDalaran()
  local service = Part("CheckpointService")

  if type(service) ~= "table" or type(service.UseCheckpoint) ~= "function" then
    return false, "Ebonhold's own addon isn't loaded, so I can't use the waystones."
  elseif IsInInstance() then
    return false, "Not from inside a dungeon or raid."
  elseif UnitAffectingCombat("player") then
    return false, "Not during a fight."
  end

  for _, node in ipairs(Call(service.GetCheckpoints) or {}) do
    if type(node) == "table" and node.id == DALARAN and node.unlocked == false then
      return false, "You haven't discovered Dalaran's waystone yet."
    end
  end

  if not Soon() then
    return false, "One moment, you have just asked for something."
  end

  Call(service.UseCheckpoint, DALARAN)

  return true
end

TP.OnStart(function()
  local belt = Belt()

  if belt and type(belt.OnChange) == "function" then
    Call(belt.OnChange, function() TP.Changed() end)
  end

  -- the server sends the known tomes some time after the login, and again when you learn one
  local tries = 0

  local function Look()
    tries = tries + 1

    if not TP.SaveKnown() and tries < 20 then
      TP.After(6, Look)
    end
  end

  TP.After(5, Look)

  -- which raids are open is only sent to those who ask
  TP.After(12, function()
    local send, codes = Part("sendToServer"), Part("CS")

    if not TP.Release() and type(send) == "function" and type(codes) == "table" and codes.REQUEST_RAID_FINDER_DATA then
      Call(send, codes.REQUEST_RAID_FINDER_DATA, "")
      TP.After(3, TP.Changed)
    end
  end)
end)

TP.On("CHAT_MSG_ADDON", function(prefix, text)
  local code = Part("SS", "SEND_ECHO_DISCOVERY")

  if code and type(text) == "string" and tonumber(match(text, "^(%d+)")) == code and prefix == "AAM0x9" and TP.me then
    TP.After(1, TP.SaveKnown)
  end
end)

-- are all of these words in a text?
function TP.HasWord(text, words)
  text = lower(text or "")

  for word in string.gmatch(lower(words or ""), "%S+") do
    if not find(text, word, 1, true) then
      return false
    end
  end

  return true
end
