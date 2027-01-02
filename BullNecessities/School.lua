-- Moo School: Ebonhold for everybody who is new to it (Moophisto's order after a talk with a player, December 30, 2026: "it's very overwhelming to have so much information displayed"). One window at
-- the beginning asks how somebody wants to learn it, and which modules he wants, see Enrol.lua:
--   "bit"  bit by bit: only a few modules are there at first. Whatever one runs into is explained on a small card (ViewLesson.lua), and that brings the module for it.
--   "all"  all modules, and the whole guide to read, see PageSchool.lua.
--   "off"  all modules and no cards. The guide is still there.
-- What there is to learn is in Lessons.lua. What somebody has met counts for all of his characters.

local _, BN = ...

local find, lower, match, min = string.find, string.lower, string.match, math.min

local START = { school = true, level = true, goals = true } -- these are always there
local LAST = 80                         -- at that level every module is there at last
local SEASON = 3                        -- so many Echoes until the card about reroll, banish and freeze
local WEB = 10                          -- and until Moo's Web has something to show
local NEAR = 60                         -- yards to a portal

-- What somebody likes to do, and which modules come with it: the first one right away, the second one a bit later. Up to 1.6.3 the first start asked for that, and whoever has answered it keeps it. { key, title, words, his picture, modules }
BN.LIKES = {
  { "level", "Leveling up", "The quickest way to 80, with the contracts that pay the most.", 2, { "routes" } },
  { "fight", "Dungeons and raids", "Strong builds, bosses, loot and damage.", 3, { "tomes", "meter", "maker" } },
  { "gold", "Making gold", "Selling, buying, professions and farming.", 7, { "panel", "farm" } },
  { "collect", "Collecting things", "Mounts, companions, looks and achievements.", 18, { "stable", "medals", "moodex" } },
  { "people", "Being with others", "Friends, chat, guild, and a round of cards.", 12, { "chat", "casino" } },
}

-- the windows of the button with the three dots, and the module that each of them comes with
local WITH = { nodes = "farm", moomog = "stable", picker = "tomes", myown = "tomes", echoes = "tomes", ash = "tree", prestige = "tree", anvil = "tomes", vendor = "panel", bag = "panel" }

local School = {}

BN.School = School

local lessons = {}                      -- key -> the lesson

for _, one in ipairs(BN.LESSONS) do
  lessons[one.key] = one
end

School.CHAPTERS, School.LESSONS = BN.CHAPTERS, BN.LESSONS

local quiet = false                     -- while it finds out what somebody knows already nothing comes up
local fresh = {}                        -- what has just been found in the bags: "tome", "affix"

local function Book()
  return BN.Under(BN.db, "school")
end

local function Met() return BN.Under(Book(), "met") end
local function Known() return BN.Under(Book(), "read") end
local function Tools() return BN.Under(Book(), "tools") end

function School.Lesson(key)
  return lessons[key]
end

-- where a lesson's button leads: to a page, or to what isn't one
function School.Go(see)
  if see[1] == "myown" then
    BN.MyOwn.Ask()
  else
    BN.OpenPage(see[1], see[2])
  end
end

-- "bit", "all", "off", or nil as long as nobody has been asked
function School.Mode()
  local mode = Book().mode

  return (mode == "bit" or mode == "all" or mode == "off") and mode or nil
end

function School.New()
  return Book().new and true or false
end

function School.Likes()
  return BN.Under(Book(), "likes")
end

-- are there only a few modules for now?
function School.Few()
  return School.Mode() == "bit" and not Book().full
end

-- Does this one stay hidden for now, because its time hasn't come? It isn't switched off: whoever opens it in another way gets it.
function School.Holds(name)
  if name == "school" then
    return School.Mode() == "off"
  elseif not School.Mode() then
    -- the very first start: nothing but these until the questions are answered
    return BN.opt.first and not START[name] and true or false
  elseif not School.Few() or BN.Activity.On() or START[name] or Tools()[name] then
    -- who has said what he wants to do has the modules for it, and the others rest
    return false
  end

  -- the small bar with the ashes and the list of all Torments aren't pages, but they wait, too
  return name == "torment" and not Met().torment or name == "purse" or BN.HasPage(name) or false
end

-- the same for one of the windows behind the three dots
function School.HoldsWindow(name)
  return WITH[name] ~= nil and School.Few() and School.Holds(WITH[name])
end

-- how many modules are still to come
function School.Waiting()
  local count = 0

  for _, page in ipairs(BN.AllPages()) do
    count = count + (page.name ~= "school" and BN.Switch.On(page.name) and School.Holds(page.name) and 1 or 0)
  end

  return count
end

local function Layout()
  BN.Modules.Fill()
  BN.LayoutDoors()
  BN.Changed()
end

-- A module comes in. Returns whether that's new. One that's switched off doesn't come, but its time has: it's there as soon as somebody switches it on.
function School.Join(name)
  if not School.Holds(name) or name == "school" then
    return false
  end

  Tools()[name] = time()

  if not BN.Switch.On(name) then
    return false
  end

  Layout()

  return true
end

-- all of them at once, or only those again whose time has come
function School.Full(on)
  Book().full = on and true or nil
  Layout()
end

-- What has been met and read

function School.IsMet(key)
  return Met()[key] ~= nil
end

function School.IsRead(key)
  return Known()[key] ~= nil
end

function School.Read(key)
  if lessons[key] and not Known()[key] then
    Known()[key] = time()
    BN.Changed()
  end
end

-- how many there are, how many of them have been read, and how many have been met and not read yet
function School.Count()
  local read, open = 0, 0

  for _, one in ipairs(BN.LESSONS) do
    if School.IsRead(one.key) then
      read = read + 1
    elseif School.IsMet(one.key) then
      open = open + 1
    end
  end

  return #BN.LESSONS, read, open
end

-- does somebody who knows the game itself need this one?
local function Wanted(one)
  return not one.wow or School.New()
end

-- Somebody has met something. The first time brings a card, when he wants to learn it that way, and the module for it.
function School.Meet(key)
  local one = lessons[key]

  -- at the very first start nothing counts before the questions are answered
  if not one or Met()[key] or not School.Mode() and BN.opt.first then
    return
  end

  Met()[key] = time()

  local came = School.Few() and one.tool and School.Join(one.tool) or false

  if key == "torment" and School.Few() then
    Layout()
  end

  if not quiet and School.Mode() == "bit" and Wanted(one) then
    BN.Card.Lesson(one, came)
  elseif not quiet and came then
    BN.Card.Tool(one.tool)
  end

  BN.Changed()
end

-- a module whose time has come without a lesson
local function Come(name)
  if School.Join(name) and not quiet then
    BN.Card.Tool(name)
  end
end

-- What the next lesson is, for whoever reads all of them: the one after this one, or nil at the end
function School.Next(key)
  local one = lessons[key or ""]

  return BN.LESSONS[(one and one.index or 0) + 1]
end

function School.Before(key)
  local one = lessons[key or ""]

  return one and BN.LESSONS[one.index - 1] or nil
end

-- the lesson that fits some words best: one with that key or title, or else the first one that speaks of it
function School.Find(words)
  local plain = lower(words or "")
  local inside

  for _, one in ipairs(BN.LESSONS) do
    local title = lower(one.title)

    if one.key == plain or title == plain then
      return one.key
    elseif not inside and plain ~= "" and find(title, plain, 1, true) then
      inside = one.key
    end
  end

  for _, one in ipairs(not inside and plain ~= "" and BN.LESSONS or {}) do
    if find(lower(one.text .. " " .. (one.more or "")), plain, 1, true) then
      return one.key
    end
  end

  return inside
end

-- When something has been met. Each of them is asked until it says yes for the first time.

local function Level(from)
  return function() return UnitLevel("player") >= from end
end

local function Inside(what)
  local inside, kind = IsInInstance()

  return inside and kind == what or false
end

-- a waystone that isn't open from the start: the big cities are
local CITIES = { ["Stormwind City"] = true, Ironforge = true, Darnassus = true, ["The Exodar"] = true, Orgrimmar = true, ["Thunder Bluff"] = true, Undercity = true, ["Silvermoon City"] = true }

local function Stone()
  for _, stone in ipairs(BN.Stones()) do
    if stone.open and not CITIES[stone.zone.name] and not CITIES[stone.short] then
      return true
    end
  end

  return false
end

local function Portal()
  if IsInInstance() or BN.Portals.State() ~= "known" then
    return false
  end

  for _, one in ipairs(BN.Portals.List()) do
    if (one.yards or 9999) <= NEAR then
      return true
    end
  end

  return false
end

local function InZone(...)
  for index = 1, select("#", ...) do
    if BN.zone and BN.zone.name == select(index, ...) then
      return true
    end
  end

  return false
end

local function Echoes()
  local _, all = BN.Echoes.Mine()

  return all or 0
end

local WHEN = {
  run = Level(1),
  echo = function() return BN.Echoes.Choice() ~= nil or Echoes() > 0 end,
  cards = function() return Echoes() >= SEASON end,
  ashes = function() return BN.Purse.Life("ash") > 0 or (BN.Purse.Amount("ash") or 0) > 0 end,
  healer = function() return BN.Healer.Open() or UnitLevel("player") >= 10 end,
  contract = function() return School.IsMet("healer") and (BN.Healer.Open() or UnitLevel("player") >= 15) end,
  death = function() return UnitIsDeadOrGhost("player") and true or false end,
  tree = function() return (BN.Purse.Amount("ash") or 0) > 0 end,
  lock = Level(12),
  spec = Level(9),
  stone = function() return Stone() or UnitLevel("player") >= 4 end,
  board = function() return BN.CanBoard() == "here" or UnitLevel("player") >= 6 end,
  finder = Level(15),
  dungeon = function() return Inside("party") end,
  torment = function() return (BN.Torment.Now() or 0) > 1 or UnitLevel("player") >= 80 end, -- one is Normal
  portal = Portal,
  talent = Level(10),
  tome = function() return fresh.tome or false end,
  orb = function() return BN.Echoes.Orbs() > 0 end,
  affix = function() return fresh.affix or false end,
  mount = function() return GetNumCompanions("MOUNT") > 0 or UnitLevel("player") >= 20 end,
  job = function() return BN.Trades.Mine()[1] ~= nil end,
  belt = function() return BN.Owns("vendor") or BN.Owns("mail") or BN.Owns("bank") or BN.Owns("callboard") or UnitLevel("player") >= 30 end,
  world = Level(5),
  group = function() return GetNumPartyMembers() > 0 or GetNumRaidMembers() > 0 end,
  guild = function() return IsInGuild() and true or false end,
  top = Level(80),
  raid = function() return Inside("raid") end,
  hour = function() return UnitLevel("player") >= 80 and (BN.Hour.Clock() or 0) >= 1 end,
  shard = function() return BN.Purse.Life("shard") > 0 or (BN.Purse.Amount("shard") or 0) > 0 end,
  prestige = function() return UnitLevel("player") >= 80 and BN.Call(BN.Part("PrestigeService", "CanPrestige")) and true or false end,
  endless = function()
    local earned, needed = BN.Summit.Ashes()

    return earned ~= nil and (needed or 0) > 0 and earned >= needed * 0.8
  end,
  arena = function() return UnitLevel("player") >= 77 and InZone("Icecrown") end,
  siege = function() return InZone("Wintergrasp") end,
  week = function() return UnitLevel("player") >= 80 and type(Met().top) == "number" and time() - Met().top > 3600 end,
}

-- the modules that come without a lesson
local COMES = {
  path = function() return BN.Trades.Mine()[1] ~= nil end,
  bossmods = function() return UnitLevel("player") >= 15 end,
  fishing = function() return BN.Fishing.Skill() ~= nil end,
  zoo = function() return UnitLevel("player") >= 10 end,
  atlas = function() return true end,
  moodex = function() return UnitLevel("player") >= 20 end,
  web = function() return Echoes() >= WEB end,
  ranks = function() return IsInGuild() and (IsGuildLeader() or CanGuildPromote() or CanGuildDemote()) and true or false end,
  farm = function() return UnitLevel("player") >= 25 end,
  herdbook = function() return UnitLevel("player") >= 10 end,
  mooquest = function() return BN.QuestCount() > 0 end,
  elv = function() return IsAddOnLoaded("ElvUI") and true or false end,
  mooui = function() return UnitLevel("player") >= 15 end,
  maker = function() return UnitLevel("player") >= 20 end,
  casino = function() return UnitLevel("player") >= 30 end,
  -- it does its work with the books from the shop
  money = function() return BN.Belt.Owns("auction") or BN.Belt.Owns("mail") or BN.Belt.Owns("vendor") end,
}

-- what the game says by itself
for event, key in pairs({ MERCHANT_SHOW = "vendor", AUCTION_HOUSE_SHOW = "house", MAIL_SHOW = "mail", BANKFRAME_OPENED = "bank", TRADE_SHOW = "trade", CHAT_MSG_WHISPER = "whisper" }) do
  BN.On(event, function()
    if BN.ready then
      School.Meet(key)
    end
  end)
end

BN.On("ACHIEVEMENT_EARNED", function(id)
  if BN.ready and BN.Medals.One(id) then
    School.Meet("medal")
  end
end)

-- a tome, or gear with an affix
local looked = true

BN.On("BAG_UPDATE", function() looked = false end)

local function LookIntoBags()
  if looked or fresh.tome and fresh.affix or School.IsMet("tome") and School.IsMet("affix") then
    return
  end

  looked = true

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) or 0 do
      local link = GetContainerItemLink(bag, slot)

      if link and match(link, "|h%[Tome of Echo") then
        fresh.tome = true
      elseif link and BN.Gear.AffixOf(link) then
        fresh.affix = true
      end
    end
  end
end

-- Has he met this one? A mistake in one of them must not stop the others.
local function Asks(run)
  local ok, yes = pcall(run)

  return ok and yes and true or false
end

local function Look()
  if not School.Mode() and BN.opt.first then
    return
  end

  LookIntoBags()

  -- in the order of the lessons, so that the first things come first
  for _, one in ipairs(BN.LESSONS) do
    if WHEN[one.key] and not Met()[one.key] and Asks(WHEN[one.key]) then
      School.Meet(one.key)
    end
  end

  if School.Few() then
    for name, run in pairs(COMES) do
      if School.Holds(name) and Asks(run) then
        Come(name)
      end
    end

    -- the second module of what he likes, when he has settled in
    for _, one in ipairs(BN.LIKES) do
      if School.Likes()[one[1]] and one[5][2] and UnitLevel("player") >= 12 then
        Come(one[5][2])
      end
    end

    -- at the end of the way they're all there
    if UnitLevel("player") >= LAST and School.Waiting() > 0 and School.IsMet("top") then
      School.Full(true)
    end
  end
end

-- The choice has been made. mode: see above. new: somebody who's new to the game itself. likes: the keys of BN.LIKES
function School.Begin(mode, new, likes)
  local book = Book()

  book.mode, book.new, book.full = mode, new and true or nil, nil
  book.likes = {}

  for key, on in pairs(likes or {}) do
    book.likes[key] = on and true or nil
  end

  if mode == "bit" then
    -- what he has seen before doesn't come up as a card, there would be dozens of them. It's in the guide, as something to read.
    quiet = true
    BN.Safe(function()
      local begins = UnitLevel("player") <= 2

      for _, one in ipairs(BN.LIKES) do
        if book.likes[one[1]] then
          School.Join(one[5][1])
        end
      end

      looked = false

      if not begins then
        Look()
      end
    end)
    quiet = false
  end

  Layout()
end

-- everything from the beginning, for somebody else at the same computer
function School.Forget()
  BN.db.school = nil
  fresh = {}
  Layout()
end

BN.Start(function()
  -- Whoever had this addon before gets one small question, and nothing changes for him until he answers it. See ViewLesson.lua.
  BN.Every(2, function() BN.Safe(Look) end)
end)

BN.Noted(function()
  local all, read = School.Count()

  return "School " .. (School.Mode() or "not asked") .. (School.Few() and ", " .. School.Waiting() .. " modules to come" or "") .. ", " .. min(read, all) .. " of " .. all .. " read"
end)
