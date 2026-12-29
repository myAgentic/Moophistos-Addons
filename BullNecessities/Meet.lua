-- Players who have this addon, too. When your mouse is over one of them the game's tooltip says so, and when you whisper somebody you see it, whether that's in Moo Chat or in the game's own line.
--
-- Who that is comes from the greetings in the hidden channel (Herd.lua), so it can take a minute after the login until somebody shows up. For a whisper that isn't enough: there his addon gets asked, with a
-- whisper that nobody sees. The question is for a shared build with a number that nobody has, and every version since the first one answers that with "none". No answer means that he doesn't have it.

local _, BN = ...

local Meet = {}

BN.Meet = Meet

local lower, match, min = string.lower, string.match, math.min

local SIGN = "|T" .. BN.ART .. "Icon:14|t "
local PREFIX, QUESTION = "BULLN", "get;990099"
local OURS = { BULLN = true, BNMooPeople = true, BNMooLater = true, BNCowsino = true }   -- whoever says something with one of these has it
local ANSWER = 6                        -- seconds for the answer
local KEEP, AGAIN, MOST = 1800, 180, 3600 -- so long is a yes good for, and a no. Every further no counts twice as long as the one before, up to an hour.

local known = {}                        -- small name -> { at, has = true, false or nil when he isn't there, asks = the answer is still on its way, long = for how long that's good }

local function One(name)
  known[lower(name)] = known[lower(name)] or { at = -9999 }

  return known[lower(name)]
end

-- what has come out of a question: true, false, or nil when he isn't online
local function Know(one, has)
  local news = one.has ~= has

  one.long = has and KEEP or min((one.long and not one.has and one.long or AGAIN / 2) * 2, MOST)
  one.at, one.asks, one.has = GetTime(), nil, has

  if news then
    BN.Changed()
  end
end

local function Ask(name)
  local one = One(name)

  one.at, one.asks = GetTime(), true
  BN.Share.Whisper(name, QUESTION)
  BN.After(ANSWER, function()
    if one.asks then
      Know(one, false)
    end
  end)
end

-- Does this player have it? Its version or true, false when he doesn't, and nil when nobody knows, because the question is still on its way or because he isn't there. ask: finds out when it isn't known.
function Meet.Has(name, ask)
  local herd = _G.MooHerd
  local has = name and name ~= "" and herd and herd.Uses and herd:Uses("B", name)

  if has or not name or name == "" then
    return has or nil
  end

  local one = One(name)

  if ask and BN.opt.meet and not one.asks and GetTime() - one.at > (one.long or AGAIN) and name ~= BN.name then
    Ask(name)
  end

  return one.has
end

-- the same in words, or nil
function Meet.Words(name, has)
  if has then
    return BN.Speak("%s uses Bull Necessities by Moophisto", name) .. (type(has) == "string" and " " .. has or "")
  elseif has == false then
    return BN.Speak("%s doesn't use Bull Necessities by Moophisto", name)
  end
end

-- A small Moophisto that shows it: in color for a yes, gray and crossed out for a no, and nothing as long as nobody knows. mark:Put(name)
function Meet.Mark(parent, size)
  local mark = CreateFrame("Frame", nil, parent)

  mark:SetWidth(size)
  mark:SetHeight(size)
  mark:EnableMouse(true)
  mark.art = BN.UI.Art(mark, "Icon", 0, 0, size, size, "ARTWORK")
  mark.cross = BN.UI.Art(mark, "Cross", size * 0.42, -size * 0.42, size * 0.58, size * 0.58, "OVERLAY")
  mark.cross:SetVertexColor(0.95, 0.42, 0.3)
  BN.UI.Tip(mark, function() return Meet.Words(mark.name, mark.has) end, function()
    return mark.has and "Builds, tables in the Cowsino and one talk with all characters work with this player." or "No answer from their side. The addon is free, and EbonForge installs it with one click."
  end)

  function mark:Put(name)
    local has = nil

    if name and BN.opt.meet then
      has = Meet.Has(name, true)
    end

    self.name, self.has = name, has
    BN.UI.Show(self, has ~= nil)
    BN.UI.Show(self.cross, has == false)
    self.art:SetDesaturated(has == false)
    self.art:SetAlpha(has and 1 or 0.6)
  end

  mark:Hide()

  return mark
end

BN.On("CHAT_MSG_ADDON", function(prefix, _, way, who)
  if OURS[prefix] and way == "WHISPER" and who and who ~= "" then
    local one = One(who)
    local news = not one.has

    Know(one, true)

    if news then
      BN.People.Met(who)
    end
  end
end)

BN.Channel.OnLeft(function(name)
  local one = known[lower(name)]

  if one and one.asks then
    Know(one, nil)
  end
end)

-- a line of his: he's there, so it's worth asking him again if he wasn't, or didn't have it
BN.On("CHAT_MSG_WHISPER", function(_, name)
  local one = name and known[lower(name)]

  if one and not one.has and not one.asks and GetTime() - one.at > 20 then
    known[lower(name)] = nil
  end
end)

local function OnUnit(tooltip)
  local _, unit = tooltip:GetUnit()

  if not BN.ready or not BN.opt.meet or not unit or not UnitIsPlayer(unit) then
    return
  end

  local has = Meet.Has((UnitName(unit)))

  if has then
    tooltip:AddLine(SIGN .. "Bull Necessities by Moophisto" .. (type(has) == "string" and " |cff9d8fa8" .. has .. "|r" or ""), 1, 0.82, 0.4)
  end
end

GameTooltip:HookScript("OnTooltipSetUnit", function(self) BN.Safe(OnUnit, self) end)

-- The game's own line: the small Moophisto stands at its right end while it's a whisper

local marks = {}                        -- a line to write in -> its mark

local function Line(box)
  local who = box:GetAttribute("chatType") == "WHISPER" and box:GetAttribute("tellTarget")

  if not BN.ready or not who and not marks[box] then
    return
  elseif not marks[box] then
    marks[box] = Meet.Mark(box, 16)
    marks[box]:SetPoint("RIGHT", -10, 0)
  end

  marks[box]:Put(who and match(who, "^[^%-]+") or nil)
end

BN.Start(function()
  if type(_G.ChatEdit_UpdateHeader) == "function" then
    hooksecurefunc("ChatEdit_UpdateHeader", function(box)
      BN.Safe(Line, box)
    end)
  end

  BN.View(function()
    for box, mark in pairs(marks) do
      if box:IsShown() then
        mark:Put(mark.name)
      end
    end
  end)
end)
