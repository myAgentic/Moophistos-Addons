-- Dungeon Lockout Countdown, the timer for Ebonhold's ten dungeons an hour, with the Cowsino For Moogenerates to kill the time until the next one. All of it is a part of Bull Necessities by Moophisto, too, and
-- most files are the same ones there. This one has small versions of what they expect from the rest of that suite.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.

local _, BN = ...

local floor = math.floor

BN.TITLE, BN.LETTER = "Dungeon Lockout Countdown by Moophisto", "C"
BN.TOURS = {}

-- its own settings, out of all those that the suite has
local KEEP = { "lang", "winsize", "textsize", "light", "barsize", "bell", "timer", "timeridle", "timernote", "timerlock", "timerraids", "casinooffer", "casinosound" }
local options = {}

for _, name in ipairs(KEEP) do
  options[name] = BN.DEFAULTS[name]
end

for name in pairs(BN.DEFAULTS) do
  BN.DEFAULTS[name] = options[name]
end

-- here the timer is the whole point, so it's always there
BN.DEFAULTS.timeridle, BN.DEFAULTS.first = true, false

-- Is the whole suite there? It has all of this itself, so this one keeps still.
function BN.Idle()
  return IsAddOnLoaded("Bull" .. "Necessities") and true or false
end

-- The suite writes its purse in here, too, see Twin.lua there. Whatever happens with it in here goes on from that one.
BN.On("PLAYER_LOGOUT", function()
  local casino = BN.ready and BN.db.casino

  if type(casino) == "table" and casino.twin then
    casino.from, casino.twin = casino.twin, nil
    BN.Till.Save()
  end
end)

function BN.Round(number)
  return floor(number + 0.5)
end

function BN.InDungeon()
  local name, kind = GetInstanceInfo()

  return kind == "party" and name and { name = name } or nil
end

function BN.InRaid()
  return select(2, IsInInstance()) == "raid"
end

-- the number of the world chat, the English one when there are several
function BN.WorldChat()
  local list, number = { GetChannelList() }, nil

  for index = 1, #list - 1 do
    local name = type(list[index]) == "number" and type(list[index + 1]) == "string" and string.lower(list[index + 1])

    if name and (name == "world" or name == "world-en" or name == "worlden") then
      return list[index]
    elseif name and string.match(name, "^world%-?%a%a?$") then
      number = number or list[index]
    end
  end

  return number
end

function BN.GuideOpen()
  return false
end

function BN.LinkEcho()
  return false
end

function BN.WingIn()
  return nil
end

function BN.NameKeys()
end

function BN.Cheer()
end

BN.Level = { On = function() return false end }
BN.Torment = { Told = function() end }
BN.Modules = { Shown = function() return false end, Frame = function() end }

-- The one thing that can be switched off is the Cowsino. Then only the timer is left.
local Switch = {}

BN.Switch = Switch

function Switch.On(name)
  return not (name == "casino" and BN.opt and BN.opt.nocows)
end

-- the whole suite also has modules that only rest
Switch.May = Switch.On

function Switch.Set(name, on)
  if name == "casino" and on ~= Switch.On(name) then
    BN.opt.nocows = not on or nil

    if not on then
      BN.ClosePage(name)
    end

    BN.Changed()
  end
end

-- does this addon do that by itself? option: one with a tick in the settings
function BN.Does(option)
  return BN.opt[option] and (string.sub(option, 1, 6) ~= "casino" or Switch.On("casino")) and true or false
end
