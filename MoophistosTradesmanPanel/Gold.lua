-- Gold: what each of your characters has, and the Warband bank, which all of them share. When a bank opens, everything above what you
-- want to keep can go in there by itself, and come back out when a character has too little.
--
-- Ebonhold's bank doesn't talk through the game's functions. Its own library has ExtBankMove(), and calls ExtBank_OnPacket() with each
-- answer as a row of hexadecimal numbers. The last ten bytes are which store is shown (1 is the Warband bank), its gold in copper, and
-- whether it has been opened. The special "bags" below stand for: show a store, put gold in, take gold out.

local _, TP = ...

local floor, max, min = math.floor, math.max, math.min
local format = string.format
local sub = string.sub

local SHOW, PUT, GET = 240, 241, 242
local CONTENT = 20                      -- the bags of the shown store are counted from here
local LEAST = 10000                     -- a gold: less than that isn't worth a trip
local LIMIT = 2000000000                -- 200,000 gold: time for a warning

local open = false
local store                             -- the store that Ebonhold's window shows, nil until the first answer
local moving                            -- { put, copper, at, before }
local answers = 0                       -- how often the bank has told its state
local visiting = false                  -- this panel is at the Toolbelt's bank for a moment, see Visit
local shutAt                            -- when the bank didn't open for that. No more tries for a while.

local function Byte(hex, from)
  return tonumber(sub(hex, from, from + 1), 16)
end

-- four bytes, the lowest one first
local function Long(hex, from)
  return Byte(hex, from) + Byte(hex, from + 2) * 256 + Byte(hex, from + 4) * 65536 + Byte(hex, from + 6) * 16777216
end

-- An answer from the bank. A server without a Warband bank leaves out the last ten bytes, so their place is worked out from the rest.
local function Read(hex)
  if type(hex) ~= "string" or #hex < 10 then
    return
  end

  local kind, bags = Byte(hex, 1), Byte(hex, 5)

  if not kind or not bags then
    return
  end

  local at = 7 + (kind == 0 and bags * 20 or 0)
  local low, high = Byte(hex, at), Byte(hex, at + 2)

  if not low or not high then
    return
  end

  local first, places = at + 4, low + high * 256

  at = first + places * 46

  local shown, state = Byte(hex, at), Byte(hex, at + 18)

  if not shown or not state then
    return
  end

  -- what lies in it: 23 bytes for each place
  local list = {}

  for index = 0, places - 1 do
    local cell = first + index * 46
    local ending = Long(hex, cell + 36)

    list[index + 1] = { Byte(hex, cell) - CONTENT, Byte(hex, cell + 2), Long(hex, cell + 4), Long(hex, cell + 12), ending >= 2147483648 and ending - 4294967296 or ending }
  end

  TP.Safe(TP.SaveCells, shown, kind == 0, list)

  -- and how much room there is: a line of ten bytes for each bag in it, the last one is its size
  if kind == 0 then
    local room, shelves = 0, {}

    for index = 0, bags - 1 do
      local bag, size = Long(hex, 9 + index * 20), Byte(hex, 25 + index * 20)

      if bag ~= 0 then
        room = room + size
        shelves[Byte(hex, 7 + index * 20)] = { id = bag, size = size }
      end
    end

    TP.SaveRoom(shown, room, shelves)
  end

  local copper = 0

  for index = 7, 0, -1 do
    copper = copper * 256 + (Byte(hex, at + 2 + index * 2) or 0)
  end

  store, answers = shown, answers + 1
  TP.realm.warband.gold, TP.realm.warband.open, TP.realm.warband.seen = copper, state == 1, time()

  if open then
    TP.After(0.2, TP.Settle)
  end

  TP.Changed()
end

function TP.AtBank()
  return open
end

function TP.HasWarband()
  return type(_G.ExtBankMove) == "function"
end

-- the Warband bank: { gold, open, seen }. All of it is nil until a bank has been open once.
function TP.Warband()
  return TP.realm.warband
end

-- what you want this character to keep, in copper
function TP.Keep()
  return (TP.me.keep or TP.opt.keep) * 10000
end

-- Puts copper in (put = true) or takes it out. Only while a bank is open. done(ok, why)
function TP.MoveGold(put, copper, done)
  local bank = TP.realm.warband

  done = done or function() end
  copper = floor(copper)

  if not TP.HasWarband() then
    return done(false, "The Piggy Bank isn't there. Is Ebonhold's own addon switched on?")
  elseif not open then
    return done(false, "Open a bank first.")
  elseif bank.open == false then
    return done(false, "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank.")
  elseif moving then
    return done(false, "One moment, gold is already on its way.")
  end

  copper = put and min(copper, GetMoney()) or min(copper, bank.gold or 0, TP.CAP - GetMoney())

  if copper < 1 then
    return done(false, put and "You have nothing to put in." or "There is nothing to take out.")
  end

  local before, shown = GetMoney(), store or 0

  moving = true

  if shown ~= 1 then
    _G.ExtBankMove(SHOW, 1, 0, 0, 0)
  end

  _G.ExtBankMove(put and PUT or GET, 0, 0, 0, copper)

  if shown ~= 1 then
    _G.ExtBankMove(SHOW, shown, 0, 0, 0)
  end

  TP.Wait(6, function()
    if put and GetMoney() <= before - copper or not put and GetMoney() >= before + copper then
      return true
    end
  end, function(ok, why)
    moving = nil

    if ok then
      TP.Say(put and "Put %s into the Piggy Bank." or "Took %s out of the Piggy Bank.", TP.Money(copper))
    end

    done(ok, why)
    TP.Changed()
  end)
end

-- so little that it's time to fill it up, in copper: never more than what it keeps
function TP.FillAt()
  local keep = TP.me.keep or TP.opt.keep

  return min(keep, TP.opt.fillat or keep) * 10000
end

-- What should go in (more than 0) or come out (less than 0) so that this character has what you want it to keep
function TP.Surplus()
  return GetMoney() - TP.Keep()
end

-- Moves that. asked: somebody has pressed a button for it, otherwise only what you want to happen by itself. done(ok, why, moved). Returns
-- false when there is nothing to do.
local function Level(asked, done)
  local bank, more = TP.realm.warband, TP.Surplus()

  local function Moved(ok, why)
    done(ok, why, ok)
  end

  if not bank.open then
    if asked then
      done(false, "The Piggy Bank isn't unlocked yet. That costs 1,000 gold once, at any bank.")
    end

    return asked
  elseif more >= LEAST and (asked or TP.opt.deposit) then
    TP.MoveGold(true, more, Moved)
  elseif more <= -LEAST and (bank.gold or 0) >= LEAST and (asked or TP.opt.fill and GetMoney() < TP.FillAt()) then
    TP.MoveGold(false, -more, Moved)
  elseif asked then
    done(false, more < 0 and "The Piggy Bank has nothing to give." or "This character already has what you want it to keep.")
  else
    return false
  end

  return true
end

-- Closes the bank, and puts back on the screen what it has pushed away: this panel on its page, and the auction house. The game's own window
-- goes, too, even when another addon has taught it not to listen.
local function Shut(page, house)
  if open then
    CloseBankFrame()
  end

  if BankFrame and BankFrame:IsShown() then
    HideUIPanel(BankFrame)
  end

  TP.ComeBack(page, house)
end

-- At a bank that you've opened, once for each time. It stays open, because you may want something else there, unless you don't.
local settled = false
local camePage, cameHouse               -- what was on the screen before it opened

function TP.Settle()
  if open and not moving and not settled and TP.realm.warband.seen then
    settled = Level(false, function(ok)
      if ok and open and TP.opt.shut then
        Shut(camePage, cameHouse)
      end
    end)
  end
end

-- the same for this visit once more, after the rules have changed
function TP.SettleAgain()
  settled = false
  TP.Settle()
end

-- The bank's own window doesn't come up as long as it doesn't hear that a bank has opened. An addon for bags may have done the same to it for
-- good, and then it has to stay like that.
local hushed = false

-- ElvUI has a window of its own for the bank, which would come up together with this one. It's kept from doing that in the same places as the game's.
local quiet = false
local theirs                            -- { bags = the part of ElvUI that looks after bags, open = its own way to open the bank }

local function Theirs()
  local core = type(_G.ElvUI) == "table" and _G.ElvUI[1]
  local ok, bags = pcall(function() return type(core) == "table" and core:GetModule("Bags", true) end)

  if theirs or not ok or type(bags) ~= "table" or type(bags.OpenBank) ~= "function" then
    return
  end

  local show, shut = bags.OpenBank, bags.CloseBank

  theirs = { bags = bags, open = show }

  bags.OpenBank = function(...)
    if not quiet then
      return show(...)
    end
  end

  -- when its bank wasn't up there's nothing to close, and your bags stay open
  if type(shut) == "function" then
    bags.CloseBank = function(self, ...)
      if type(self) ~= "table" or type(self.BankFrame) ~= "table" or self.BankFrame:IsShown() then
        return shut(self, ...)
      end
    end
  end
end

local function Hush(on)
  quiet = on and true or false
  Theirs()

  if not BankFrame then
    return
  elseif on and BankFrame:IsEventRegistered("BANKFRAME_OPENED") then
    hushed = true
    BankFrame:UnregisterEvent("BANKFRAME_OPENED")
  elseif not on and hushed then
    hushed = false
    BankFrame:RegisterEvent("BANKFRAME_OPENED")
  end
end

-- One bag takes the place of the game's window, see PageBag.lua. It stays shut for as long as that's what you want.
function TP.HushBank()
  if not visiting then
    Hush(TP.opt.onebag)
  end
end

-- the game's window after all, for bags in the bank and more room
function TP.GameBank()
  if open and theirs and type(theirs.bags.BagFrame) == "table" then
    TP.Safe(theirs.open, theirs.bags)
  elseif BankFrame and open then
    if type(BankFrame_OnEvent) == "function" then
      TP.Safe(BankFrame_OnEvent, BankFrame, "BANKFRAME_OPENED")
    end

    if not BankFrame:IsShown() then
      ShowUIPanel(BankFrame)
    end
  end
end

-- the same with ours out of the way, for a click
function TP.TheirBank()
  TP.GameBank()
  TP.StepAside("piggy")
end

-- is the panel at the bank for a moment on its own?
function TP.Visiting()
  return visiting
end

TP.OnStart(TP.HushBank)

-- To the Toolbelt's bank and back: opens it, and when it has told what's in there, run(back) does something. After back(ok, why) it closes
-- right away, and what was on the screen before is there again, this panel and the auction house. The bank's own window stays shut all the
-- time, because it would push the auction house off the screen, and this panel together with it. Returns false and why not.
local function Visit(run, done)
  local house, page, before = TP.AtAuction(), TP.Current(), answers
  local ok, why, wait = TP.OpenPart("bank", true)

  if not ok then
    return false, why, wait
  end

  local function Back(fine, problem, ...)
    visiting = false
    Hush(TP.opt.onebag)
    Shut(page, house)
    done(fine, problem, ...)
  end

  visiting = true
  Hush(true)
  TP.Wait(8, function()
    if open and answers > before then
      return true
    end
  end, function(there)
    if there then
      run(Back)
    else
      shutAt = GetTime()
      Back(false, "The bank didn't open, so nothing has happened.")
    end
  end)

  return true
end

-- is gold on its way right now?
function TP.GoldMoves()
  return moving and true or false
end

-- At the bank that's open, or with the Toolbelt's one: run(back) does something there, and back(ok, why, ...) closes the bank and puts this panel up again. Then
-- done(ok, why, ...). Returns false and why not.
function TP.AtTheBank(run, done)
  if visiting or moving then
    return false, "One moment, something is already on its way."
  elseif not open then
    return Visit(run, done)
  end

  local page = TP.Current()

  run(function(ok, why, ...)
    Shut(page)
    done(ok, why, ...)
  end)

  return true
end

-- What the button does: gold into the Warband bank or out of it, until this character has what you want it to keep. A bank that's open closes
-- after that, the other way is the Toolbelt's bank. Returns false and why not.
function TP.BankFromHere()
  if visiting or moving then
    return false, "One moment, gold is already on its way."
  elseif not open then
    return Visit(function(back) Level(true, back) end, function(ok, why)
      if not ok then
        TP.Tell(why, true)
      end
    end)
  end

  Level(true, function(ok, why, moved)
    if moved then
      Shut(TP.Current())
    elseif not ok then
      TP.Tell(why, true)
    end
  end)

  return true
end

-- takes this much out, at a bank or with the Toolbelt's one. Returns false and why not.
function TP.TakeGold(copper)
  local function Told(ok, why)
    if not ok then
      TP.Tell(why, true)
    end
  end

  if visiting or moving then
    return false, "One moment, gold is already on its way."
  elseif copper < 1 then
    return false, "Type how much you want."
  elseif not open then
    return Visit(function(back) TP.MoveGold(false, copper, back) end, Told)
  end

  local page, house = TP.Current(), nil

  TP.MoveGold(false, copper, function(ok, why)
    Told(ok, why)

    if ok then
      Shut(page, house)
    end
  end)

  return true
end

-- after collecting mail: only if you want that, and only if it's worth it
function TP.BankAfterMail()
  if TP.opt.deposit and TP.opt.anywhere and TP.Owns("bank") and TP.realm.warband.open and TP.Surplus() >= 100 * LEAST
    and not UnitAffectingCombat("player") then
    TP.After(3, TP.BankFromHere)
  end
end

-- Gold for something that is about to be bought, straight from the Warband bank, if you want that. With the Toolbelt's bank this works at
-- the auction house, too.

-- can this sum be paid, with the Warband bank's help if it has to be?
function TP.CanPay(copper)
  local bank, missing = TP.realm.warband, copper - GetMoney()

  return missing <= 0 or TP.opt.draw and TP.HasWarband() and bank.open ~= false and (not bank.gold or bank.gold >= missing) and copper <= TP.CAP
    and (open or TP.Owns("bank") and (not shutAt or GetTime() - shutAt > 300)) and true or false
end

-- What's missing for this sum, and where some of it is
function TP.Short(copper)
  return format("You're %s short.%s", TP.Coins(copper - GetMoney()), (TP.realm.warband.gold or 0) < 10000 and "" or not TP.Owns("bank")
    and " The Piggy Bank has some, at any bank." or not TP.opt.draw and " The Piggy Bank has a tick for that." or "")
end

-- need: the copper that has to be on hand. most: take out enough for this much, so that several things only need one trip. done(ok, why, wait).
-- wait: it was only too soon, and in so many seconds it can be done
function TP.Draw(need, most, done)
  if GetMoney() >= need then
    return done(true)
  elseif not TP.CanPay(need) then
    return done(false, TP.Short(need))
  elseif visiting or moving then
    return done(false, "One moment, gold is already on its way.", 1)
  end

  local function Take(back)
    local bank, missing = TP.realm.warband, need - GetMoney()

    if (bank.gold or 0) < missing then
      return back(false, "You don't have enough gold, not even with the Piggy Bank.")
    end

    TP.MoveGold(false, max(missing, min((most or 0) - GetMoney(), bank.gold)), back)
  end

  if open then
    return Take(done)
  end

  local ok, why, wait = Visit(Take, done)

  if not ok then
    done(false, why, wait)
  end
end

-- All characters on this realm: { name, money = nil when nobody knows it yet, seen, class, me, person }, the richest first, and the sum with the Warband bank
function TP.Everybody()
  local list, sum = {}, TP.realm.warband.gold or 0

  for name, person in pairs(TP.realm.people) do
    list[#list + 1] = { name = name, money = person.money, seen = person.seen, class = person.class, me = name == TP.name,
      person = person }
    sum = sum + (person.money or 0)
  end

  table.sort(list, function(a, b)
    if a.money ~= b.money then
      return (a.money or -1) > (b.money or -1)
    end

    return a.name < b.name
  end)

  return list, sum
end

-- close to the most that a character can carry?
function TP.NearCap()
  return GetMoney() >= LIMIT
end

TP.OnStart(function()
  -- the library calls this one by its name, so a hook on it hears every answer
  if type(_G.ExtBank_OnPacket) == "function" then
    hooksecurefunc("ExtBank_OnPacket", function(hex) TP.Safe(Read, hex) end)
  end
end)

TP.On("BANKFRAME_OPENED", function()
  open, settled = true, visiting
  camePage, cameHouse = TP.WasUp()
  TP.Changed()
end)

TP.On("BANKFRAME_CLOSED", function()
  open = false
  TP.Changed()
end)
