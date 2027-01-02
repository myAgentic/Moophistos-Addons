-- One recipe, so many times: what that needs, getting exactly what's missing out of your banks, and the button for it in the game's own window for professions. The idea comes from toxiso.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local max, min = math.max, math.min
local format, match = string.format, string.match

local NAMED = 3                         -- so many missing things are said by name

-- the materials for one recipe, as { { id, how many for one }, ... }: { { id, name, need, have = in your bags, stored = in your banks, short = still needed, get = so many of those are in your banks }, ... },
-- and how many things in all are short, and in your banks
function TP.PartsFor(parts, count)
  local list, by, short, get = {}, {}, 0, 0

  for _, part in ipairs(parts) do
    local one = by[part[1]]

    if not one then
      one = { id = part[1], name = TP.Thing(tostring(part[1])) or part[3] or "Item " .. part[1], need = 0 }
      by[part[1]], list[#list + 1] = one, one
    end

    one.need = one.need + part[2] * count
  end

  for _, one in ipairs(list) do
    one.have, one.stored = TP.Have(one.id)
    one.short = max(0, one.need - one.have)
    one.get = min(one.short, one.stored)
    short, get = short + one.short, get + one.get
  end

  return list, short, get
end

-- can this character get at its banks right now, wherever it is?
function TP.BanksInReach()
  return TP.AtBank() or TP.Owns("bank")
end

-- "3 Titanium Bar, 2 Eternal Fire and 1 more"
local function Missing(parts, count)
  local words, more = {}, 0

  for _, one in ipairs((TP.PartsFor(parts, count))) do
    -- by what's in the bags now, because the banks have just been emptied of it
    if one.short > 0 and #words < NAMED then
      words[#words + 1] = format("%d %s", one.short, one.name)
    elseif one.short > 0 then
      more = more + 1
    end
  end

  return words[1] and table.concat(words, ", ") .. (more > 0 and format(" and %d more", more) or "") or nil
end

-- Gets exactly what's missing for so many of them out of the bank, the Extended bank and the Warband bank. At a bank, or with the Toolbelt's one from anywhere. Returns false and why not.
function TP.Grab(name, parts, count)
  local want, some = {}, false
  local what = count > 1 and format("%d %s", count, name) or name

  for _, one in ipairs((TP.PartsFor(parts, count))) do
    if one.short > 0 then
      want[one.id], some = one.short, true
    end
  end

  if not some then
    return false, format("Everything for %s is in your bags.", what)
  elseif UnitAffectingCombat("player") then
    return false, "Not during a fight."
  elseif GetCursorInfo() then
    return false, "Put down first what you have on the mouse."
  elseif not TP.BanksInReach() then
    return false, "Go to a bank first."
  end

  return TP.Fetch(want, function(ok, why, got)
    local missing = Missing(parts, count)
    local words = (got or 0) > 0 and format("Got %s. ", TP.Plural(got, "thing")) or ""

    if missing then
      TP.Tell(format("%s%sStill missing for %s: %s.", words, not ok and why and why .. " " or "", what, missing), true)
    else
      TP.Tell(format("%sNow you have everything for %s.", words, what))
    end
  end)
end

-- In the game's own window for professions, for those who like that one better: the same for the recipe and the number that are picked there

local button, buys

-- the recipe that's picked: name, its materials, how many
local function Picked()
  local index = GetTradeSkillSelectionIndex()
  local name, kind = nil, nil

  if index and index > 0 then
    name, kind = GetTradeSkillInfo(index)
  end

  if not name or kind == "header" then
    return nil
  end

  local parts = {}

  for part = 1, GetTradeSkillNumReagents(index) do
    local words, _, count = GetTradeSkillReagentInfo(index, part)
    local id = tonumber(match(GetTradeSkillReagentItemLink(index, part) or "", "item:(%d+)"))

    if id and count then
      parts[#parts + 1] = { id, count, words }
    end
  end

  return name, parts, max(1, TradeSkillInputBox and TradeSkillInputBox:IsVisible() and tonumber(TradeSkillInputBox:GetText()) or 1)
end

local function Refresh()
  local name, parts, count = Picked()
  local short, level = 0, TradeSkillCreateButton:GetFrameLevel() + 4

  -- the window puts everything in it onto one level each time it opens
  if button:GetFrameLevel() ~= level then
    button:SetFrameLevel(level)
    buys:SetFrameLevel(level)
  end

  if name then
    short = select(2, TP.PartsFor(parts, count))
  end

  button:SetText(TP.Fetching() and "Getting them..." or name and short == 0 and "All there" or "Grab materials")
  UI.Enable(buys, name and TP.ToBuy(parts, count) > 0)
  UI.Enable(button, name and short > 0 and not TP.Fetching() and TP.BanksInReach())
end

local function Attach()
  if button or not TradeSkillFrame or not TradeSkillCreateButton then
    return
  end

  button = UI.Quiet(UI.Push(TradeSkillFrame, "Grab materials", 0, 0, 112, function()
    local name, parts, count = Picked()

    if name then
      local ok, why = TP.Grab(name, parts, count)

      if not ok then
        TP.Tell(why, true)
      end

      Refresh()
    end
  end))
  button:ClearAllPoints()
  button:SetPoint("BOTTOMRIGHT", TradeSkillCreateButton, "TOPRIGHT", 0, 8)
  UI.Tip(button, "Grab materials", "Takes exactly what's missing for the number below out of your bank, your Extra bank and the Piggy Bank. At any bank, or from anywhere with the Toolbelt's one.")

  buys = UI.Quiet(UI.Push(TradeSkillFrame, "Buy", 0, 0, 54, function()
    local name, parts, count = Picked()

    if name then
      TP.BuyParts(name, parts, count)
    end
  end))
  buys:ClearAllPoints()
  buys:SetPoint("LEFT", button, "RIGHT", 4, 0)
  UI.Tip(buys, "Buy materials", "Shows what's still missing after your bags and banks, where it's sold and what it costs. Nothing is bought before you click on the sum.")

  local since = 0

  button:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since > 0.3 then
      since = 0
      Refresh()
    end
  end)
  Refresh()
end

TP.On("ADDON_LOADED", function(addon)
  if addon == "Blizzard_TradeSkillUI" then
    Attach()
  end
end)
TP.On("TRADE_SKILL_SHOW", Attach)
TP.OnStart(Attach)
