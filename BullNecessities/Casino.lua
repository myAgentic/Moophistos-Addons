-- The Cowsino: roulette, blackjack, slots and poker, for the time in which no dungeon lets you in. At level 80 there are ten dungeons an hour, and after the last one of them this offers itself with a
-- small note, counts down to the next one, and says when it's free.
--
-- What one plays for are chips, and they're only for fun: they can't be bought, sold or given to anybody, and they have nothing to do with gold. Everybody begins with some, gets more for each dungeon and
-- once a day, and whoever has lost them all gets a few from the house. One purse for all of your characters.
--
-- This file knows the purse, the clock and the note. Each game has a file of its own: Roulette.lua, Blackjack.lua, Slots.lua, and Poker.lua with PokerNet.lua. PageCasino.lua is the page for all of them.

local _, BN = ...

local UI = BN.UI
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local TOP = 80
local START = 1000                      -- the chips that everybody begins with
local DAILY = 500                       -- the first visit of a day
local DUNGEON, RAID, TENTH = 100, 1000, 500     -- for a dungeon, for a whole raid, and once more for the last dungeon that fits into an hour
local HELP, BROKE, AGAIN = 200, 5, 600  -- with fewer chips than the second number you get so many from the house, and not again before so many seconds
local HOUR = 3600
local WORTH = 180                       -- the note only comes when the next dungeon is at least so many seconds away
local SELDOM, NEVER = 1500, 4 * HOUR    -- and not again before so many seconds, or so many after a No
local CALM = 6                          -- seconds after a loading screen
local WIDE, HIGH, PIC = 318, 84, 52     -- the note
local STAY, COMES, GOES = 25, 0.2, 0.6  -- seconds that it stays, until it's all there, and until it's gone

local Casino = { games = {} }

BN.Casino = Casino

local note                              -- the small note on the screen
local block                             -- { offered, came }: no dungeon lets you in right now
local settled = 0
local alive                             -- there was still a boss alive in the dungeon that you're in, so its end is worth something
local news                              -- { text, at }: what the page says about your chips

-- BN.db.casino = { chips, peak = the most that there ever were, day = of the last daily chips, help = when the house has helped, runs, gifts = what dungeons have brought since your last visit,
-- owed = { roulette = what a round would still bring }, tenth = when there were chips for a full hour, asked = when the note has come, no = when you've said no to it, games = { roulette = { rounds, staked, back, best } } }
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

-- puts chips on the table. false when there aren't enough of them
function Casino.Stake(amount)
  local store = Store()

  if amount <= 0 or store.chips < amount then
    return false
  end

  store.chips = store.chips - amount

  return true
end

-- What's still on its way to you from a game: whoever logs out in the middle of a round gets that at the next login
function Casino.Owe(game, amount)
  BN.Under(Store(), "owed")[game] = amount > 0 and floor(amount) or nil
end

-- chips come back from a game, with or without more of them
function Casino.Back(amount, game)
  local store = Store()

  if game then
    Casino.Owe(game, 0)
  end

  store.chips = store.chips + max(0, floor(amount))
  store.peak = max(store.peak, store.chips)
end

-- One round of a game is over: what was on the table, and what came back
function Casino.Count(game, stake, back)
  local one = BN.Under(BN.Under(BN.db, "casino"), "games")

  one = BN.Under(one, game)
  one.rounds = (one.rounds or 0) + 1
  one.staked = (one.staked or 0) + stake
  one.back = (one.back or 0) + back
  one.best = max(one.best or 0, back - stake)
end

-- { rounds, staked, back, best } of a game
function Casino.Record(game)
  local one = (Store().games or {})[game] or {}

  return { rounds = one.rounds or 0, staked = one.staked or 0, back = one.back or 0, best = one.best or 0 }
end

-- What the chips are worth that one can put down: more when you have many. Five of them, the smallest first.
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

-- what the page says about your chips for a while, or nil
function Casino.News()
  return news and GetTime() - news.at < 12 and news.text or nil
end

-- you've come in: the chips of the day, and what dungeons have brought meanwhile
function Casino.Visit()
  local store, today = Store(), floor(time() / 86400)

  if block then
    block.came = true
  end

  if store.day ~= today then
    store.day = today
    Casino.Back(DAILY)
    Tell(BN.Speak("%d chips for your first visit today", DAILY))
  end

  if (store.runs or 0) > 0 then
    Tell(format("%s for %s", BN.Plural(store.gifts or 0, "chip"), BN.Plural(store.runs, "dungeon")))
  end

  store.runs, store.gifts = nil, nil
end

-- has somebody with no chips waited long enough? The seconds that are left, 0 when it's now, nil with chips.
function Casino.Broke()
  local store = Store()

  if store.chips >= BROKE then
    return nil
  end

  return max(0, min(AGAIN, (store.help or 0) + AGAIN - time()))
end

-- the house helps
function Casino.Help()
  if Casino.Broke() == 0 then
    Store().help = time()
    Casino.Back(HELP)
    Casino.Sound("LOOTWINDOWCOINSOUND")
    Tell(BN.Speak("%d chips from the house. Better luck this time!", HELP))
    BN.Changed()
  end
end

-- The clock

-- How it stands with the dungeons of this hour: how many you've done, how many there are, and the seconds until the next one, nil when it's free. nil below level 80.
function Casino.Clock()
  if UnitLevel("player") < TOP then
    return nil
  end

  local count, wait = BN.Level.Hour()

  return count, select(3, BN.DungeonHour()) or 10, wait
end

-- Back to the dungeons: Moovelong goes on by itself, everybody else gets the game's own finder
function Casino.Leave()
  BN.ClosePage("casino")

  if not BN.Level.On() and _G.ToggleLFDParentFrame and not (_G.LFDParentFrame and _G.LFDParentFrame:IsShown()) then
    _G.ToggleLFDParentFrame()
  end
end

-- The note

local function Live(self)
  local age = GetTime() - self.at

  if MouseIsOver(self) then
    -- it's being read
    self.at = GetTime() - max(COMES, min(age, STAY - 4))
    self:SetAlpha(1)
  elseif age < COMES then
    self:SetAlpha(age / COMES)
  elseif age < STAY then
    self:SetAlpha(1)
  elseif age < STAY + GOES then
    self:SetAlpha(1 - (age - STAY) / GOES)
  else
    self:Hide()
  end

  if self.wait then
    local _, _, wait = Casino.Clock()

    self.line:SetText(wait and BN.Speak("The next one is free in %s", BN.Clock(wait)) or "The next one is free now")
  end
end

local function Build()
  note = CreateFrame("Frame", "BullNecessitiesCowsino", UIParent)
  note:Hide()
  note:SetWidth(WIDE)
  note:SetHeight(HIGH)
  note:SetFrameStrata("HIGH")
  UI.Sizable(note, "cowsino", false)
  UI.Place(note, "cowsino", 0, 190)
  UI.Drag(note, "cowsino")
  UI.Fill(note, 0.075, 0.057, 0.1, 0.95)
  UI.Edge(note, 0.9)
  UI.Moo(note, 17, 10, -16, PIC)
  note.title = UI.Line(note, "GameFontNormal", PIC + 20, -12, WIDE - PIC - 30)
  note.line = UI.Line(note, "GameFontHighlightSmall", PIC + 20, -30, WIDE - PIC - 30)
  note.yes = UI.Button(note, "", PIC + 20, -51, 128, function()
    note:Hide()
    note.run()
  end, "main", 22)
  note.no = UI.Button(note, "", PIC + 154, -51, 82, function()
    note:Hide()

    if note.wait then
      Store().no = time()
    end
  end, "quiet", 22)
  note:SetScript("OnUpdate", Live)
end

local function Show(title, line, yes, run, no, wait)
  if not note then
    Build()
  end

  note.says = title
  note.title:SetText(title)
  note.line:SetText(line)
  note.yes:Words(yes)
  note.no:Words(no)
  note.run, note.wait, note.at = run, wait, GetTime()
  note:SetAlpha(0)
  note:Show()
end

-- a note for something else of the Cowsino
function Casino.Notice(title, line, yes, run, no)
  Show(title, line, yes, run, no)
end

function Casino.Note()
  return note
end

-- the note goes away, when it's still that one
function Casino.Quiet(title)
  if note and note:IsShown() and note.says == title then
    note:Hide()
  end
end

-- all bosses of a dungeon or a raid are dead: that's worth some chips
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

local function MayAsk(wait)
  local store = Store()

  return wait > WORTH and BN.Does("casinooffer") and time() - (store.asked or 0) > SELDOM and time() - (store.no or 0) > NEVER and GetTime() - settled > CALM and not IsInInstance()
    and not UnitAffectingCombat("player") and not UnitIsDeadOrGhost("player") and not BN.PageOpen("casino") and not BN.GuideOpen() and not BN.opt.first and not UI.Asking()
end

local function Look()
  Runs()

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
    local came = block.came or BN.PageOpen("casino")

    block = nil

    if came and BN.Does("casinooffer") and not UnitAffectingCombat("player") then
      Casino.Sound("ReadyCheck")
      Show("A dungeon is free again", BN.Speak("Your %s wait for you here", BN.Tongue(BN.Plural(Casino.Chips(), "chip"))), "To the dungeons", Casino.Leave, "Play on")
    elseif note then
      note:Hide()
    end
  end

  if block and not block.offered and MayAsk(wait) then
    block.offered = true
    Store().asked = time()
    Show(BN.Speak("%d dungeons done, that's all for this hour", most), "", "To the Cowsino", function() BN.OpenPage("casino") end, "Not now", true)
  end
end

BN.On("PLAYER_ENTERING_WORLD", function()
  settled, alive = GetTime(), nil
end)

BN.Start(function()
  settled = GetTime()

  for game, amount in pairs(BN.Under(Store(), "owed")) do
    Store().owed[game] = nil
    Casino.Back(tonumber(amount) or 0)
  end

  BN.Every(2, function()
    if BN.Switch.On("casino") then
      BN.Safe(Look)
    end
  end)
end)
