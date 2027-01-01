-- Cowsino For Moogenerates: roulette, blackjack, craps, slots and poker, for the time in which no dungeon lets you in. At level 80 there are ten dungeons an hour, and after the last one of them this offers itself
-- with a small note, counts down to the next one, and says when it's free.
--
-- What one plays for are cowpies, and they're only for fun: they can't be bought, sold or traded, and they have nothing to do with gold. Everybody begins with some and gets more for each dungeon and each
-- raid. Whoever has lost them all has to ask Moophisto, see Tokens.lua. One purse for all of your characters.
--
-- This file knows the purse, the clock and the note. Each game has a file of its own: Roulette.lua, Blackjack.lua, Slots.lua, and Poker.lua with PokerTable.lua. The floor with all of the others on it is in
-- Floor.lua and Guests.lua, and PageCasino.lua is the page for all of them.

local _, BN = ...

local UI = BN.UI
local floor, max, min = math.floor, math.max, math.min
local format, match = string.format, string.match

local START = 1000                      -- the cowpies that everybody begins with
local LAUNCH = 2000                     -- and once more so many, because the Cowsino has opened
local DUNGEON, RAID, TENTH = 100, 1000, 500     -- for a dungeon, for a whole raid, and once more for the last dungeon that fits into an hour
local BROKE = 5                         -- with fewer cowpies than that one can't play any more
local HOUR = 3600
local WORTH = 180                       -- the note only comes when the next dungeon is at least so many seconds away
local SELDOM, NEVER = 1500, 4 * HOUR    -- and not again before so many seconds, or so many after a No
local CALM = 6                          -- seconds after a loading screen

local Casino = { games = {} }

BN.Casino = Casino

local block                             -- { offered }: no dungeon lets you in right now
local settled = 0
local alive                             -- there was still a boss alive in the dungeon that you're in, so its end is worth something
local news                              -- { text, at }: what the page says about your cowpies

-- BN.db.casino = { chips = your cowpies, peak = the most that there ever were, runs, gifts = what dungeons have brought since your last visit, and more in Tokens.lua,
-- owed = { roulette = what a round would still bring }, ante = { roulette = "what was put in for that.what the round brings.1 against other players" }, tenth = when there were some for a full hour, asked = when the note has come, no = when you've said no to it, launch = when the first gift was shown, minted = what
-- Moophisto has taken for himself, ever = you've been in here, mark and rich: see Riches.lua, games = { roulette = { rounds, staked, back, best, others = { rounds, staked, back } } } }
local function Store()
  local store = BN.Under(BN.db, "casino")

  store.chips = tonumber(store.chips) or START
  store.peak = max(tonumber(store.peak) or 0, store.chips)

  return store
end

function Casino.Sound(name)
  if BN.opt.casinosound then
    PlaySound(name)
  end
end

-- The purse

function Casino.Chips()
  return Store().chips
end

function Casino.Peak()
  return Store().peak
end

-- puts cowpies on the table. false when there aren't enough of them
function Casino.Stake(amount)
  local store = Store()

  if amount <= 0 or store.chips < amount then
    return false
  end

  store.chips = store.chips - amount

  -- the last of them
  if store.chips == 0 and amount >= BROKE * 5 then
    BN.Safe(Casino.AllIn)
  end

  return true
end

-- What's still on its way to you from a game: whoever logs out in the middle of a round gets that at the next login. stake: what was put in, as soon as it's certain how the round ends for somebody who leaves
-- now, and back: what it brings, when that isn't the same (at poker the cowpies in front of you come back as well). Then the round counts, too. others: other players sit at that table.
function Casino.Owe(game, amount, stake, back, others)
  BN.Under(Store(), "owed")[game] = amount > 0 and floor(amount) or nil
  BN.Under(Store(), "ante")[game] = stake and stake > 0 and format("%.0f.%.0f.%d", stake, back or amount, others and 1 or 0) or nil
  BN.Safe(BN.Riches.Risk, game, stake or 0, others)
end

-- cowpies come back from a game, with or without more of them
function Casino.Back(amount, game)
  local store = Store()

  if game then
    Casino.Owe(game, 0)
  end

  store.chips = store.chips + max(0, floor(amount))
  store.peak = max(store.peak, store.chips)
end

-- One round of a game is over: what was on the table, and what came back. others: against other players, that's written down once more. They can lose to each other on purpose.
function Casino.Count(game, stake, back, others)
  -- a contest that's over by now doesn't get this round any more
  BN.Safe(BN.Riches.CupEnds)

  local one = BN.Under(BN.Under(BN.db, "casino"), "games")

  one = BN.Under(one, game)
  one.rounds = (one.rounds or 0) + 1
  one.staked = (one.staked or 0) + stake
  one.back = (one.back or 0) + back
  one.best = max(one.best or 0, back - stake)

  if others then
    local theirs = BN.Under(one, "others")

    theirs.rounds, theirs.staked, theirs.back = (theirs.rounds or 0) + 1, (theirs.staked or 0) + stake, (theirs.back or 0) + back
  end

  BN.Safe(BN.Riches.Round)
end

-- { rounds, staked, back, best } of a game
function Casino.Record(game)
  local one = (Store().games or {})[game] or {}

  return { rounds = one.rounds or 0, staked = one.staked or 0, back = one.back or 0, best = one.best or 0 }
end

-- What the chips on the tables are worth: more when you have many. Five of them, the smallest first.
function Casino.Values()
  local chips, times = Casino.Chips(), 1

  while chips >= 50000 * times do
    times = times * 10
  end

  return { times, 5 * times, 25 * times, 100 * times, 500 * times }
end

local function Tell(text)
  news = { text = text, at = GetTime() }
end

Casino.Tell = Tell

-- what the page says about your cowpies for a while, or nil
function Casino.News()
  return news and GetTime() - news.at < 12 and news.text or nil
end

-- you've come in: what dungeons have brought meanwhile
function Casino.Visit()
  local store = Store()

  store.ever = true
  BN.Countdown.Came()

  if store.broken then
    store.broken = nil
    Tell("Somebody has changed this purse by hand, so it begins again.")
  end

  if (store.runs or 0) > 0 then
    Tell(format("%s for %s", BN.Plural(store.gifts or 0, "cowpie"), BN.Plural(store.runs, "dungeon")))
  end

  store.runs, store.gifts = nil, nil
end

-- nothing left to play with?
function Casino.Broke()
  return Store().chips < BROKE
end

-- have you ever been in here?
function Casino.Ever()
  return Store().ever and true or false
end

-- writes to somebody
function Casino.Whisper(name)
  if BN.HasPage("chat") and BN.Switch.On("chat") then
    BN.OpenPage("chat", name)
  elseif _G.ChatFrame_SendTell then
    _G.ChatFrame_SendTell(name)
  end
end

-- Moophisto is the bank: what he takes for himself doesn't count on the list of those who have the most
function Casino.Mint(amount)
  local store = Store()

  store.minted = (store.minted or 0) + amount
  Casino.Back(amount)
end

-- The clock and the note are those of the timer, see Hour.lua and Countdown.lua

Casino.Clock, Casino.Leave = BN.Hour.Clock, BN.Hour.Go

-- a note for something else of the Cowsino. With the Cowsino switched off there's none.
function Casino.Notice(title, line, yes, run, no)
  if BN.Switch.On("casino") then
    BN.Countdown.Notice(title, line, yes, run, no)
  end
end

function Casino.Note()
  return BN.Countdown.Note()
end

-- the note goes away, when it's still that one
function Casino.Quiet(title)
  BN.Countdown.Quiet(title)
end

-- all bosses of a dungeon or a raid are dead: that's worth some of them
local function Runs()
  local bosses = IsInInstance() and BN.Bosses()

  if not bosses or bosses.all == 0 then
    return
  elseif not bosses.cleared then
    alive = true
  elseif alive then
    local store = Store()
    local gift = BN.InRaid() and RAID or DUNGEON

    alive = nil
    store.runs, store.gifts = (store.runs or 0) + 1, (store.gifts or 0) + gift
    Casino.Back(gift)
  end
end

-- is this a good moment for a note?
local function Calm()
  return GetTime() - settled > CALM and not IsInInstance() and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") and not BN.PageOpen("casino") and not BN.GuideOpen() and not BN.opt.first
    and not UI.Asking() and not BN.Tour:On()
end

local function MayAsk(wait)
  local store = Store()

  return wait > WORTH and BN.Does("casinooffer") and time() - (store.asked or 0) > SELDOM and time() - (store.no or 0) > NEVER and Calm()
end

-- Everybody got some when the Cowsino opened, on top of what they had. Once for each account, also for those who come later.
local function Launch()
  local store = Store()

  if not store.launch then
    store.launch = "new"
    Casino.Back(LAUNCH)
  end

  if store.launch == "new" and Calm() then
    store.launch = time()
    Casino.Sound("LOOTWINDOWCOINSOUND")
    Casino.Notice("Cowsino For Moogenerates is open!", BN.Speak("%s for you, on the house", BN.Tongue(BN.Plural(LAUNCH, "cowpie"))), "To the Cowsino", function() BN.OpenPage("casino") end, "Later")
  end
end

local function Look()
  Runs()
  Launch()

  local count, most, wait = Casino.Clock()

  if wait and not block then
    local store = Store()

    block = {}

    if count and count >= most and time() - (store.tenth or 0) > HOUR then
      store.tenth = time()
      store.runs, store.gifts = max(1, store.runs or 0), (store.gifts or 0) + TENTH
      Casino.Back(TENTH)
    end
  elseif not wait and block then
    block = nil
  end

  if block and not block.offered and MayAsk(wait) then
    block.offered = true
    Store().asked = time()
    BN.Countdown.Notice(BN.Speak("%d dungeons done, that's all for this hour", most), "", "To the Cowsino", function() BN.OpenPage("casino") end, "Not now", true, function() Store().no = time() end)
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  settled, alive = GetTime(), nil
end)

BN.Start(function()
  settled = GetTime()

  -- what was still on its way when you left
  local owed, ante = BN.Under(Store(), "owed"), BN.Under(Store(), "ante")

  Store().owed, Store().ante = {}, {}

  for _, amount in pairs(owed) do
    Casino.Back(tonumber(amount) or 0)
  end

  for game, text in pairs(ante) do
    local stake, back, others = match(tostring(text), "^(%d+)%.(%d+)%.(%d)$")

    -- up to 1.5.4 it was only the stake
    Casino.Count(game, tonumber(stake or text) or 0, tonumber(back or owed[game]) or 0, others == "1")
  end

  BN.Every(2, function()
    if BN.Switch.On("casino") then
      BN.Safe(Look)
    end
  end)
end)
