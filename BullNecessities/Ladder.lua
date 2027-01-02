-- The list with every level of Torment. It drops down from any button, one click switches, and it's the same in all of Moophisto's addons.
-- Copyright (C) 2026 Moophisto. License: GNU GPL v2, see LICENSE.txt.
--
-- The same file is in each addon that needs it, and the newest one does the work. It only shows things: which levels there are, which ones are open and what
-- happens after a click comes from outside. Ebonhold counts from 1 for Normal, 2 is Torment I, and 255 is Torment CCLIV. That number is called tier here.

local CreateFrame = MooSize.Frame
local VERSION = 3

local old = _G.MooLadder

if type(old) == "table" and (old.version or 0) >= VERSION then
  return
end

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, gsub, sub, upper = string.format, string.gsub, string.sub, string.upper

local Ladder = type(old) == "table" and old or {}

_G.MooLadder = Ladder
Ladder.version = VERSION

local ROW, TALL = 18, 10                -- how high a level is, and how many are below each other
local WIDE, ALONE = 88, 176             -- how wide a column is, and how wide the only one
local EDGE = 8
local PAGE = 30                         -- so many levels at a time
local WORLD, LADDER = 11, 31            -- up to Torment X the open world has it, too, and up to Torment XXX it pays more
local SIDE = 230                        -- so much room the tooltip needs next to the list
local STEPS = { { 100, "C" }, { 90, "XC" }, { 50, "L" }, { 40, "XL" }, { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }
local VALUES = { I = 1, V = 5, X = 10, L = 50, C = 100 }

-- 30 is "XXX"
function Ladder.Roman(level)
  local text = ""

  for _, step in ipairs(STEPS) do
    while level >= step[1] do
      text, level = text .. step[2], level - step[1]
    end
  end

  return text
end

-- "CCLIV" is 254. nil for everything that isn't written the right way.
function Ladder.FromRoman(text)
  local sum, before = 0, 0

  text = upper(text or "")

  for index = #text, 1, -1 do
    local value = VALUES[sub(text, index, index)]

    if not value then
      return nil
    end

    sum, before = sum + (value < before and -value or value), max(before, value)
  end

  return sum > 0 and Ladder.Roman(sum) == text and sum or nil
end

function Ladder.Name(tier)
  return (not tier or tier <= 1) and "Normal" or "Torment " .. Ladder.Roman(tier - 1)
end

-- What somebody has typed: "normal", "0", "12", "xii" or "torment xii". Returns the tier, or nil.
function Ladder.Read(text)
  text = gsub(gsub(upper(text or ""), "TORMENT", ""), "%s", "")

  if text == "NORMAL" or text == "N" or text == "0" then
    return 1
  end

  local level = tonumber(text) and floor(tonumber(text)) or Ladder.FromRoman(text)

  return level and level > 0 and level + 1 or nil
end

local function Round(value)
  return floor(value + 0.5)
end

-- What a level brings, line by line. data: Ebonhold's own table for it, or nil. say: turns words into another language.
function Ladder.Brings(tier, data, say)
  local gives, lines = data and data.rewards, {}

  say = say or function(text) return text end

  if tier <= 1 then
    return { say("Enemies are as strong as in the original game.") }
  elseif type(gives) ~= "table" then
    return lines
  end

  local gold, kill, extra = gives.gold_multiplier or 1, gives.creature_xp_multiplier or 1, (gives.extra_item_count or 0) + (gives.extra_item_chance or 0) / 100

  lines[1] = say(format("Gold +%d%%, experience +%d%%", Round((gold - 1) * 100), Round((kill - 1) * 100)))

  if (gives.affix_chance or 0) > 0 then
    lines[#lines + 1] = say(format("%d%% of the items have an affix", Round(gives.affix_chance)))
  end

  if extra > 0 then
    lines[#lines + 1] = say(format("%s more items from every enemy", (gsub(format("%.1f", extra), "%.0$", ""))))
  end

  if (gives.clear_shard_multiplier or 1) > 1 then
    lines[#lines + 1] = say(format("Soul Shards of a dungeon or raid x%s", (gsub(format("%.1f", gives.clear_shard_multiplier), "%.0$", ""))))
  end

  if tier > LADDER then
    lines[#lines + 1] = say("Above Torment XXX only the enemies get stronger.")
  elseif tier > WORLD then
    lines[#lines + 1] = say("Only in dungeons and raids. The open world stays on Torment X.")
  end

  return lines
end

-- The list

local list, shield, how                 -- how: what the one who opened it wants, see Open
local owner, page

local function Ask(what, ...)
  local value = how[what]

  if type(value) == "function" then
    return value(...)
  end

  return value
end

local function Say(text)
  return how.say and how.say(text) or text
end

local function Line(parent, font, x, y, width, side)
  local line = MooSize.Text(parent, font)

  line:SetPoint("TOPLEFT", x, y)
  line:SetWidth(width)
  line:SetJustifyH(side or "LEFT")

  return line
end

local function Seat(part, x, y)
  part:ClearAllPoints()
  part:SetPoint("TOPLEFT", x, y)
end

local function Shade(frame, red, green, blue, alpha, layer)
  local shade = frame:CreateTexture(nil, layer or "BACKGROUND")

  shade:SetTexture(red, green, blue, alpha)
  shade:SetAllPoints()

  return shade
end

local function Edge(frame, alpha)
  for index, ends in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
    local side = frame:CreateTexture(nil, "BORDER")

    side:SetTexture(0.7, 0.45, 0.24, alpha)
    side:SetPoint(ends[1])
    side:SetPoint(ends[2])
    side:SetWidth(1)
    side:SetHeight(1)
    frame[index] = side
  end
end

-- the tooltip next to the list, so that it never covers what's in it
local function Tip(row)
  local tier = row.tier
  local shut = not Ask("open", tier)

  GameTooltip:SetOwner(list, "ANCHOR_NONE")
  GameTooltip:ClearAllPoints()

  if (list:GetRight() or 0) + SIDE < (UIParent:GetRight() or 0) then
    GameTooltip:SetPoint("TOPLEFT", list, "TOPRIGHT", 3, 0)
  else
    GameTooltip:SetPoint("TOPRIGHT", list, "TOPLEFT", -3, 0)
  end

  GameTooltip:SetText(Say(row.words or Ladder.Name(tier)), 1, 0.82, 0.4)

  if tier == Ask("now") then
    GameTooltip:AddLine(Say("You're on this one."), 0.5, 0.9, 0.55, true)
  elseif shut then
    GameTooltip:AddLine(Ask("why", tier) or Say("Not unlocked yet."), 1, 0.45, 0.35, true)
  end

  for _, line in ipairs(Ask("tip", tier) or {}) do
    GameTooltip:AddLine(line, 0.95, 0.92, 0.95, true)
  end

  GameTooltip:Show()
end

local function Click(row)
  local tier = row.tier

  if tier ~= Ask("now") and not Ask("open", tier) then
    PlaySound("igQuestLogAbandonQuest")
    return
  end

  local pick = how.pick

  PlaySound("igMainMenuOptionCheckBoxOn")
  Ladder.Close()
  pick(tier)
end

local function Row(parent)
  local row = CreateFrame("Button", nil, parent)

  row:SetHeight(ROW)
  row.here = Shade(row, 0.93, 0.66, 0.25, 0.3)

  local lit = row:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.85, 0.6, 0.13)
  lit:SetAllPoints()
  row.name = Line(row, "GameFontHighlightSmall", 7, -4, 80)
  row.digits = Line(row, "GameFontHighlightSmall", 0, -4, 24, "RIGHT")
  row.digits:SetTextColor(0.55, 0.5, 0.58)
  row.lock = row:CreateTexture(nil, "OVERLAY")
  row.lock:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-LOCK")
  row.lock:SetTexCoord(0, 0.71875, 0, 0.875)
  row.lock:SetWidth(11)
  row.lock:SetHeight(14)
  row:SetScript("OnClick", Click)
  row:SetScript("OnEnter", Tip)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return row
end

local function Put(row, tier, x, y, width, words)
  local open, now = Ask("open", tier) and true or false, Ask("now") == tier

  row.tier, row.words = tier, words
  Seat(row, x, y)
  row:SetWidth(width)
  row.name:SetWidth(width - 30)
  row.name:SetText(words and Say(words) or tier == 1 and Say("Normal") or Ladder.Roman(tier - 1))
  Seat(row.digits, width - 31, -4)
  row.digits:SetText(tier > 1 and not words and open and tier - 1 or "")

  if now then
    row.name:SetTextColor(1, 0.86, 0.45)
  elseif open then
    row.name:SetTextColor(0.97, 0.94, 0.97)
  else
    row.name:SetTextColor(0.5, 0.46, 0.53)
  end

  -- a padlock where the number would be
  Seat(row.lock, width - 19, -2)

  if open or now then
    row.lock:Hide()
  else
    row.lock:Show()
  end

  if now then
    row.here:Show()
  else
    row.here:Hide()
  end

  row:Show()
end

local function Push(parent, width, run)
  local push = CreateFrame("Button", nil, parent)

  push:SetWidth(width)
  push:SetHeight(20)
  Shade(push, 0.2, 0.13, 0.28, 1)
  Edge(push, 0.8)

  local lit = push:CreateTexture(nil, "HIGHLIGHT")

  lit:SetTexture(1, 0.85, 0.6, 0.15)
  lit:SetAllPoints()
  push.words = Line(push, "GameFontHighlightSmall", 2, -5, width - 4, "CENTER")
  push:SetScript("OnClick", run)

  return push
end

-- The highest one that's open. There are more than two hundred to ask for, so that's done now and then only.
local high, askedAt = 1, 0

local function Highest()
  local top = Ask("top")

  if GetTime() - askedAt > 3 then
    askedAt, high = GetTime(), 1

    for tier = top, 2, -1 do
      if Ask("open", tier) then
        high = tier
        break
      end
    end
  end

  return high, top
end

local function Build()
  shield = CreateFrame("Button", nil, UIParent)
  shield:SetFrameStrata("FULLSCREEN_DIALOG")
  shield:SetAllPoints(UIParent)
  shield:RegisterForClicks("AnyUp")
  shield:SetScript("OnClick", function() Ladder.Close() end)
  shield:Hide()

  list = MooSkin.Night(CreateFrame("Frame", "MooLadderList", UIParent))
  list:SetFrameStrata("FULLSCREEN_DIALOG")
  list:SetFrameLevel(shield:GetFrameLevel() + 10)
  list:SetClampedToScreen(true)
  list:EnableMouse(true)
  list:EnableMouseWheel(true)
  Shade(list, 0.075, 0.055, 0.1, 0.985)
  Edge(list, 0.9)
  list.rows = {}

  for index = 1, PAGE + 2 do
    list.rows[index] = Row(list)
  end

  -- above the columns: where each of them counts, because the open world stops at Torment X
  list.world = Line(list, "GameFontNormalSmall", 0, 0, 80)
  list.deep = Line(list, "GameFontNormalSmall", 0, 0, 160)

  -- more than thirty: pages, and a box for a number
  list.back = Push(list, 26, function() Ladder.Turn(-1) end)
  list.back.words:SetText("<")
  list.on = Push(list, 26, function() Ladder.Turn(1) end)
  list.on.words:SetText(">")
  list.range = Line(list, "GameFontHighlightSmall", 0, 0, 90, "CENTER")
  list.ask = Line(list, "GameFontHighlightSmall", 0, 0, 80, "RIGHT")
  list.box = CreateFrame("EditBox", nil, list)
  list.box:SetWidth(38)
  list.box:SetHeight(20)
  list.box:SetAutoFocus(false)
  list.box:SetNumeric(true)
  list.box:SetMaxLetters(3)
  list.box:SetFontObject(MooSize.Font("ChatFontSmall"))
  list.box:SetTextInsets(6, 4, 0, 0)
  Shade(list.box, 0.02, 0.015, 0.03, 1)
  Edge(list.box, 0.7)
  list.box:SetScript("OnEscapePressed", function() Ladder.Close() end)
  list.box:SetScript("OnEnterPressed", function(self)
    local tier = Ladder.Read(self:GetText())

    if tier and tier <= Ask("top") then
      if Ask("open", tier) then
        Click({ tier = tier })
      else
        Ladder.Turn(0, tier)
      end
    end
  end)
  list:SetScript("OnMouseWheel", function(_, turn) Ladder.Turn(turn > 0 and -1 or 1) end)

  -- below: where you can switch, and a way to get there
  list.foot = Line(list, "GameFontHighlightSmall", EDGE, 0, 100)
  list.go = Push(list, 70, function()
    local go = Ask("go")

    Ladder.Close()

    if go then
      go[2]()
    end
  end)

  -- Walking into an inn or a level that's open now changes what it says
  local passed = 0

  list:SetScript("OnUpdate", function(_, elapsed)
    passed = passed + elapsed

    if passed > 0.5 then
      passed = 0
      Ladder.Draw()
    end
  end)
  list:SetScript("OnHide", function()
    shield:Hide()
    owner = nil

    if GameTooltip:GetOwner() == list then
      GameTooltip:Hide()
    end
  end)
  list:Hide()
  -- Escape closes it
  tinsert(UISpecialFrames, "MooLadderList")
end

function Ladder.Draw()
  if not list or not list:IsShown() then
    return
  end

  local best, top = Highest()
  local pages = max(1, ceil((max(best, min(top, LADDER)) - 1) / PAGE))
  local single = best <= WORLD
  local columns = single and 1 or 3
  local column = single and ALONE or WIDE
  local width = columns * column + 2 * EDGE

  page = max(1, min(page or 1, pages))

  local first = (page - 1) * PAGE + 2
  local last = min(top, single and WORLD or first + PAGE - 1)
  local used, y = 1, -EDGE

  Put(list.rows[1], 1, EDGE, y, width - 2 * EDGE)
  y = y - ROW - 3

  if single then
    list.world:Hide()
    list.deep:Hide()
  else
    local both = first <= WORLD

    Seat(list.world, EDGE + 6, y - 1)
    list.world:SetWidth(column - 6)
    list.world:SetText(both and Say("Everywhere") or "")
    list.world:Show()
    Seat(list.deep, EDGE + (both and column or 0) + 6, y - 1)
    list.deep:SetWidth((both and 2 or 3) * column - 6)
    list.deep:SetText(Say("Only dungeons and raids"))
    list.deep:SetTextColor(0.95, 0.55, 0.35)
    list.deep:Show()
    y = y - 15
  end

  for tier = first, last do
    local place = tier - first

    used = used + 1
    Put(list.rows[used], tier, EDGE + floor(place / TALL) * column, y - place % TALL * ROW, column)
  end

  y = y - min(TALL, last - first + 1) * ROW

  -- the next ones open all together
  if single and top > WORLD then
    used = used + 1
    Put(list.rows[used], WORLD + 1, EDGE, y, width - 2 * EDGE, "XI to XXX")
    y = y - ROW
  end

  for index = used + 1, #list.rows do
    list.rows[index]:Hide()
  end

  y = y - 5

  for _, part in ipairs({ list.back, list.on, list.range, list.ask, list.box }) do
    if pages > 1 then
      part:Show()
    else
      part:Hide()
    end
  end

  if pages > 1 then
    Seat(list.back, EDGE, y)
    Seat(list.range, EDGE + 28, y - 5)
    list.range:SetWidth(100)
    list.range:SetText(Ladder.Roman(first - 1) .. " - " .. Ladder.Roman(last - 1))
    Seat(list.on, EDGE + 130, y)
    Seat(list.box, width - EDGE - 38, y)
    Seat(list.ask, width - EDGE - 38 - 78, y - 5)
    list.ask:SetWidth(72)
    list.ask:SetText(Say("Number"))
    y = y - 25
  end

  local foot, go = Ask("foot"), Ask("go")

  if foot and foot ~= "" then
    Seat(list.foot, EDGE + 2, y - (go and 4 or 0))
    list.foot:SetWidth(width - 2 * EDGE - 4 - (go and 78 or 0))
    list.foot:SetText(foot)
    list.foot:SetTextColor(0.78, 0.72, 0.8)
    list.foot:Show()
  else
    list.foot:Hide()
    list.foot:SetText("")
  end

  if go then
    list.go.words:SetText(go[1])
    Seat(list.go, width - EDGE - 70, y)
    list.go:Show()
  else
    list.go:Hide()
  end

  if foot and foot ~= "" or go then
    y = y - max(go and 22 or 0, (foot and foot ~= "" and list.foot:GetHeight() or 0) + (go and 4 or 0)) - 2
  end

  list:SetWidth(width)
  list:SetHeight(EDGE - y - 2)
end

-- by: pages forward or back. to: the page with this tier.
function Ladder.Turn(by, to)
  page = to and ceil(max(1, to - 1) / PAGE) or (page or 1) + by
  Ladder.Draw()
end

function Ladder.IsOpen(button)
  return list ~= nil and list:IsShown() and (not button or owner == button) and true or false
end

function Ladder.Close()
  if list then
    list:Hide()
  end
end

-- button: it hangs below it, or above when there's more room. A second click on the same one closes it.
-- wants: { now = the tier that you're on, top = the last one there is, open(tier) = may you play it, why(tier) = what it needs, pick(tier) = your click,
-- tip(tier) = lines about it, foot = a line below, go = { words, run } for a button next to that line, say(text) = turns words into another language }.
-- Everything but pick can be a value or a function that gives it.
function Ladder.Open(button, wants)
  if Ladder.IsOpen(button) then
    Ladder.Close()
    return
  end

  if not list then
    Build()
  end

  how, owner, askedAt = wants, button, -99
  page = ceil(max(1, (Ask("now") or 1) - 1) / PAGE)
  list.box:SetText("")
  list:Show()
  shield:Show()
  Ladder.Draw()

  -- where there's room, on a window that may have another size than the rest
  local scale = button:GetEffectiveScale() / UIParent:GetEffectiveScale()

  list:ClearAllPoints()

  if (button:GetBottom() or 0) * scale - list:GetHeight() < 4 and (UIParent:GetTop() or 0) - (button:GetTop() or 0) * scale > (button:GetBottom() or 0) * scale then
    list:SetPoint("BOTTOMRIGHT", button, "TOPRIGHT", 0, 1)
  else
    list:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -1)
  end

  PlaySound("igMainMenuOptionCheckBoxOn")
end
