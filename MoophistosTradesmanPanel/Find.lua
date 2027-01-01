-- "Find it yourself": where a tome drops, how often, and about how many runs that is, for everybody who'd rather go there than pay. What you look for
-- stays in view in a small window on the screen, with your tries, and so do the reagents that you track. An addon that knows the way can lead you there.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, gsub, max = string.format, string.gsub, math.max

local MOST = 5                          -- tomes in view at the same time
local WIDTH, ROW = 252, 36

local info, view = {}, {}

-- the addon that knows the way to this one, if there is any
local function Guide(item)
  local bull = _G.BullNecessities

  if type(bull) == "table" and type(bull.CanFarm) == "function" and type(bull.Farm) == "function" then
    local ok, yes = pcall(bull.CanFarm, item)

    return ok and yes and bull or nil
  end
end

-- "Mage-type enemies", for tomes that come from a kind of enemy
local function Kind(item)
  local tome = TP.Tome(item)
  local words = tome and TP.DropHint(item)

  return words and gsub(gsub(words, "^Can be found on ", ""), "^Can be found ", "") or nil
end

-- Where it comes from: { who, where, chance, runs, drop, open }, the best one first
function TP.FindList(item)
  local list, kind = {}, Kind(item)

  for _, drop in ipairs(TP.Drops(item)) do
    list[#list + 1] = { who = drop.boss, where = drop.place, chance = drop.best >= 99.5 and "100%" or (gsub(format(drop.best < 10 and "%.1f%%" or "%d%%", drop.best), "%.0%%", "%%")),
      runs = TP.Runs(drop), drop = drop, open = TP.IsOpen(drop) ~= false }
  end

  -- the kind of enemy only when it says more than the name of a boss
  if kind and not (list[1] and string.find(kind, list[1].who, 1, true)) then
    list[#list + 1] = { who = kind, where = "out in the world", chance = "?", runs = "nobody knows", open = true }
  end

  return list
end

-- Keeping it in view

function TP.Finding(item)
  return TP.me.find[item]
end

local function Count()
  local count = 0

  for _ in pairs(TP.me.find) do
    count = count + 1
  end

  return count
end

-- on: true or false. Returns false and why when it can't.
function TP.Find(item, on)
  if not on then
    TP.me.find[item] = nil
  elseif not TP.me.find[item] then
    if Count() >= MOST then
      return false, format("%d at the same time are enough. Take one off first.", MOST)
    end

    TP.me.find[item] = { since = time(), tries = 0, had = GetItemCount(item) or 0 }
  end

  TP.Changed()

  return true
end

-- the way there. boss: the name of the one that you've picked
function TP.LeadTo(item, boss)
  local guide = Guide(item)

  if not guide then
    return false
  end

  local ok, there = pcall(guide.Farm, item, true, boss)

  return ok and there or false
end

local function Name(item)
  local tome = TP.Tome(item)

  return tome and tome.name or GetItemInfo(item) or "Item " .. item
end

-- a boss of one of them is dead, or some creature when it comes from a kind of enemy
TP.On("COMBAT_LOG_EVENT_UNFILTERED", function(_, event, _, _, _, _, who)
  if not TP.me or not next(TP.me.find) or event ~= "UNIT_DIED" and event ~= "PARTY_KILL" then
    return
  end

  for item, one in pairs(TP.me.find) do
    local drops = TP.Drops(item)

    if event == "UNIT_DIED" and drops[1] then
      for _, drop in ipairs(drops) do
        if drop.boss == who then
          one.tries = one.tries + 1
          TP.Changed()
          break
        end
      end
    elseif event == "PARTY_KILL" and not drops[1] then
      one.tries = one.tries + 1
      TP.Changed()
    end
  end
end)

-- got it: in the bags, or learned already
local function Look()
  for item, one in pairs(TP.me and TP.me.find or {}) do
    if (GetItemCount(item) or 0) > (one.had or 0) or TP.Knows(item) then
      TP.me.find[item] = nil
      TP.Say("You've got %s%s.", Name(item), one.tries > 0 and format(", after %s", TP.Plural(one.tries, TP.Drops(item)[1] and "try" or "kill", TP.Drops(item)[1] and "tries" or "kills")) or "")
      TP.Changed()
    end
  end
end

-- "3 tries, 1% each", or "35 kills so far"
local function Tries(item, one)
  local best = TP.FindList(item)[1]

  if best and best.drop then
    return format("%s, %s each", TP.Plural(one.tries, "try", "tries"), best.chance)
  end

  return TP.Plural(one.tries, "kill") .. " so far"
end

-- The window with all places

local function Pick(one)
  info.chosen = one
  TP.Changed()
end

local function Build()
  local frame = UI.Popup("TradesmanPanelFindInfo", 470, 316, "Find it yourself", "DIALOG", true)

  info.frame = frame
  UI.Drag(frame, "findinfo")
  UI.Place(frame, "findinfo", 0, 40)
  info.icon = UI.Icon(frame, 20, -44, 32)
  info.name = UI.Label(frame, "GameFontNormal", 62, -45, 390)
  info.name:SetHeight(14)
  info.price = UI.Label(frame, "GameFontHighlightSmall", 62, -62, 390)
  info.price:SetHeight(12)

  local box = UI.Box(frame, 16, -86, 438, 128)

  for _, head in ipairs({ { "Who has it", 8, 150 }, { "Where", 166, 120 }, { "Chance", 286, 48, "RIGHT" }, { "That's", 344, 86 } }) do
    UI.Label(box, "GameFontNormalSmall", head[2], -6, head[3], head[4]):SetText(head[1])
  end

  info.list = UI.List(box, 1, -22, 436, 5, 21, { { 7, 152 }, { 165, 120 }, { 285, 48, "RIGHT" }, { 343, 82 } }, function(row, one)
    local color = one.open and "" or UI.GREY

    row.icon:SetTexture(nil)
    row.text[1]:SetText(color .. one.who)
    row.text[2]:SetText(color .. one.where)
    row.text[3]:SetText(color .. one.chance)
    row.text[4]:SetText(color .. (one.open and one.runs or "not open yet"))
  end, Pick)
  info.none = UI.Label(box, "GameFontHighlightSmall", 40, -54, 358, "CENTER")
  info.keep = UI.Tick(frame, 16, -222, 400, "Keep it in view, and count my tries", function(on)
    local ok, why = TP.Find(info.item, on)

    if not ok then
      TP.Say(why)
    end
  end)
  info.words = UI.Label(frame, "GameFontHighlightSmall", 20, -250, 430)
  info.go = UI.Big(UI.Push(frame, "Lead me there", 150, -276, 170, function()
    if TP.LeadTo(info.item, info.chosen and info.chosen.drop and info.chosen.drop.boss) then
      TP.Find(info.item, true)
      frame:Hide()
    end
  end))
  UI.Tip(info.go, "Lead me there", "Moophisto's hand points the way: to the door of the dungeon, or from one group of these enemies to the next.")
end

local function RefreshInfo()
  if not info.frame or not info.frame:IsShown() then
    return
  end

  local item = info.item
  local list = TP.FindList(item)
  local price, worth = TP.Price(tostring(item)), TP.TomeWorth(item)
  local there = false

  for _, one in ipairs(list) do
    -- the list is new each time, the choice stays the same
    if info.chosen and one.who == info.chosen.who and one.where == info.chosen.where then
      info.chosen, there = one, true
    end
  end

  if not there then
    info.chosen = list[1]
  end

  info.list.selected = info.chosen
  info.icon:SetTexture(TP.Icon(item) or "Interface\\Icons\\INV_Misc_Book_09")
  info.name:SetText(TP.Colored(Name(item), TP.Tome(item) and TP.Tome(item).quality or 1))
  info.price:SetText(price and price.count > 0 and price.low and format("Costs %s at the auction house%s.", TP.Money(price.low), worth and format(", a fair price is %s", TP.Coins(worth)) or "")
    or worth and format("Nobody sells one right now. A fair price is %s.", TP.Coins(worth)) or UI.GREY .. "Nobody sells one right now.|r")
  info.list:Set(list)
  info.none:SetText(list[1] and "" or "Nobody has written down yet where it drops.")
  info.keep:SetChecked(TP.Finding(item) ~= nil)

  local guide = Guide(item)

  info.words:SetText("The numbers are from Ebonhold's own journal.")
  UI.Enable(info.go, guide and list[1])

  if guide then
    info.go:Show()
  else
    info.go:Hide()
  end
end

-- shows it for a tome
function TP.ShowFind(item)
  if not info.frame then
    Build()
  end

  info.item, info.chosen = tonumber(item), nil
  info.frame:Show()
  info.frame:Raise()
  TP.Changed()
end

function TP.CanFind(item)
  return TP.Tome(item) ~= nil
end

-- What you look for, small on the screen: tomes with your tries, and reagents with how many you have

local function Row(index)
  local frame = view.frame
  local row = CreateFrame("Button", nil, frame)

  view.rows[index] = row
  row:SetPoint("TOPLEFT", 4, -20 - (index - 1) * ROW)
  row:SetWidth(WIDTH - 8)
  row:SetHeight(ROW - 2)
  row:RegisterForDrag("LeftButton")
  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  row:SetScript("OnDragStart", function() frame:StartMoving() end)
  row:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
  row:SetScript("OnClick", function(self, which)
    if not self.track then
      TP.ShowFind(self.item)
    elseif which == "RightButton" then
      TP.GoFarm(self.item)
    else
      TP.ShowReagents(self.item)
      TP.Go("crafts")
    end
  end)
  row.icon = UI.Icon(row, 4, -4, 26)
  row.name = UI.Label(row, "GameFontHighlightSmall", 36, -4, 180)
  row.name:SetHeight(12)
  row.line = UI.Label(row, "GameFontHighlightSmall", 36, -18, 196)
  row.line:SetHeight(12)
  row.off = CreateFrame("Button", nil, row, "UIPanelCloseButton")
  row.off:SetPoint("TOPRIGHT", 4, 4)
  row.off:SetWidth(22)
  row.off:SetHeight(22)
  row.off:SetScript("OnClick", function(self)
    local one = self:GetParent()

    if one.track then
      TP.Track(one.item, false)
    else
      TP.Find(one.item, false)
    end
  end)
  UI.Tip(row, function() return row.track and row.track.name or Name(row.item) end, function()
    if row.track then
      local one = row.track
      local best = TP.ReagentPlaces(one.id)[1]

      return format("%s%s\n\nClick: all places. Right-click: %s.", one.banks > 0 and format("%d in your bags, %d in your banks. ", one.bags, one.banks) or "", best and format("Best: %s.",
        best.names and format("%s, %s", best.names, best.zone) or best.zone) or "", TP.CanLead(one.id) and "the hand leads you there" or "the best place on the map")
    end

    return TP.Source(row.item) .. "\n\nA click shows all places, and the way there."
  end)

  return row
end

local function BuildView()
  local frame = CreateFrame("Frame", "TradesmanPanelFind", UIParent)

  view.frame, view.rows = frame, {}
  frame:SetWidth(WIDTH)
  frame:SetHeight(60)
  frame:SetFrameStrata("MEDIUM")
  UI.Drag(frame, "find")
  UI.Sizable(frame, "find")
  UI.Place(frame, "find", -552, 40)

  local back = frame:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.075, 0.06, 0.09, 0.86)
  back:SetAllPoints()
  UI.Edge(frame, 0.7)
  UI.Label(frame, "GameFontNormalSmall", 9, -6, 200):SetText("What you look for")
  UI.Fold(frame, WIDTH, 24, -2, -1)
end

local function RefreshView()
  local list = {}

  for item, one in pairs(TP.me.find) do
    list[#list + 1] = { item = item, one = one, since = one.since }
  end

  for _, one in ipairs(TP.TrackList()) do
    list[#list + 1] = { item = one.id, track = one, since = one.since }
  end

  if not list[1] and not view.frame then
    return
  elseif not view.frame then
    BuildView()
  end

  table.sort(list, function(a, b)
    if a.since ~= b.since then
      return a.since < b.since
    end

    return a.item < b.item
  end)

  if view.frame.folded then
    UI.Show(view.frame, list[1] ~= nil)
    return
  end

  for index = 1, max(#list, #view.rows) do
    local one, row = list[index], view.rows[index] or Row(index)

    UI.Show(row, one ~= nil)

    if one then
      row.item, row.track = one.item, one.track
      row.icon:SetTexture(TP.Icon(one.item) or "Interface\\Icons\\INV_Misc_Book_09")

      if one.track then
        row.name:SetText(one.track.name)
        row.line:SetText(TP.TrackWords(one.track))
      else
        local best = TP.FindList(one.item)[1]

        row.name:SetText(gsub(Name(one.item), "^Tome of Echo: ", ""))
        row.line:SetText(Tries(one.item, one.one) .. (best and "  " .. UI.GREY .. best.who .. "|r" or ""))
      end
    end
  end

  view.frame:SetHeight(24 + #list * ROW)
  UI.Show(view.frame, list[1] ~= nil)
end

TP.OnStart(function()
  for item, one in pairs(TP.me.find) do
    if type(item) ~= "number" or type(one) ~= "table" or type(one.tries) ~= "number" or type(one.since) ~= "number" then
      TP.me.find[item] = nil
    end
  end

  local watch = CreateFrame("Frame")
  local seen, since = -1, 0

  watch:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed

    if since > 0.2 and seen ~= TP.News() then
      since, seen = 0, TP.News()
      TP.Safe(RefreshInfo)
      TP.Safe(RefreshView)
    end
  end)
  local soon = false

  TP.On("BAG_UPDATE", function()
    if soon then
      return
    end

    soon = true
    TP.After(0.5, function()
      soon = false
      Look()

      -- what you track goes up while you loot
      if next(TP.me.track) then
        TP.Changed()
      end
    end)
  end)
  TP.After(3, function()
    Look()
    RefreshView()
  end)
end)
