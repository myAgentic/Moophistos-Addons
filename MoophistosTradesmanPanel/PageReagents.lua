-- The view Reagents of the page Professions: at the left the kinds, in the middle the reagents with how many you have, at the right where to get the picked
-- one. A click tracks it, and then it stays in view on the screen while you farm. See Reagents.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, gsub, max, min = string.format, string.gsub, math.max, math.min

local SIDE, GAP, MID = 140, 8, 226
local AT = SIDE + GAP + MID + GAP       -- where the right side begins
local RIGHT = TP.WIDE - AT
local ROWS, HIGH = 12, 22
local PLACES, TALL = 5, 27

local view = { kinds = {}, rows = {} }
local kind = "torment"                  -- the group that shows, or "track" or "queue"
local text = ""
local chosen, place                     -- the item, and the place of it that you've picked

-- the two lists that aren't in the data
local OWN = {
  { key = "track", title = "Tracked", icon = "Ability_Hunter_MarkedForDeath" },
  { key = "queue", title = "For my queue", icon = "INV_Misc_Note_01" },
}

local function Kinds()
  local list = { OWN[1], OWN[2] }

  for _, group in ipairs(TP.ReagentGroups()) do
    list[#list + 1] = group
  end

  return list
end

-- what the list shows: { id, name, need }
local function Things()
  local list = {}

  if text ~= "" then
    return TP.FindReagents(text)
  elseif kind == "track" then
    for _, one in ipairs(TP.TrackList()) do
      list[#list + 1] = { id = one.id, name = one.name, need = one.goal }
    end
  elseif kind == "queue" then
    for _, one in ipairs(TP.QueueNeeds()) do
      list[#list + 1] = { id = one.id, name = one.name, need = one.need }
    end
  else
    for _, group in ipairs(TP.ReagentGroups()) do
      if group.key == kind then
        return group.things
      end
    end
  end

  return list
end

-- as many names as fit into one line
local function Short(names)
  local line = ""

  for name in string.gmatch(names, "[^,]+") do
    name = strtrim(name)

    if line ~= "" and #line + #name > 42 then
      return line
    end

    line = line == "" and name or line .. ", " .. name
  end

  return line
end

local function Percent(chance)
  return chance >= 99.5 and "every time" or chance > 0 and (gsub(format(chance < 10 and "%.1f%%" or "%d%%", chance), "%.0%%", "%%")) or ""
end

function TP.BuildReagents(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.frame = frame

  local side = UI.Box(frame, 0, -26, SIDE, 290)

  view.side = side

  for index = 1, 11 do
    local button = UI.Flat(side, 4, -4 - (index - 1) * 21, SIDE - 8, function(self)
      kind, place = self.key, nil
      view.search:SetText("")
      view.search:ClearFocus()
    end)

    button:SetHeight(20)
    button.icon = UI.Icon(button, 3, -3, 14)
    button.label:ClearAllPoints()
    button.label:SetPoint("TOPLEFT", 21, -5)
    button.label:SetWidth(SIDE - 34)
    button.label:SetJustifyH("LEFT")
    view.kinds[index] = button
  end

  view.search = UI.Input(side, 12, -262, SIDE - 22, 40, "Search a reagent", function(words) text = strtrim(words) end)

  local box = UI.Box(frame, SIDE + GAP, -26, MID, 290)

  view.box = box
  UI.Label(box, "GameFontNormalSmall", 26, -7, 120):SetText("Reagent")
  UI.Label(box, "GameFontNormalSmall", 130, -7, 74, "RIGHT"):SetText("You have")
  view.list = UI.List(box, 1, -23, MID - 2, ROWS, HIGH, { { 24, 124 }, { 146, 58, "RIGHT" } }, function(row, one)
    local bags, banks = TP.Have(one.id)
    local tracked = TP.Tracked(one.id)
    local need = one.need or tracked and tracked.goal

    row.icon:SetTexture(TP.Icon(one.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.text[1]:SetText((tracked and "|cffffd200" or "") .. one.name)
    row.text[2]:SetText(need and format("%s%d|r/%d", bags + banks >= need and UI.GREEN or "", bags + banks, need) or bags + banks > 0 and tostring(bags + banks) or UI.GREY .. "-|r")
  end, function(one, which)
    if chosen ~= one.id then
      chosen, place = one.id, nil
    end

    if which == "RightButton" then
      TP.TrackThis()
    end
  end)
  view.none = UI.Label(box, "GameFontHighlightSmall", 20, -96, MID - 40, "CENTER")

  local right = UI.Box(frame, AT, -26, RIGHT, 290)

  view.right = right
  view.icon = UI.Square(right, 8, -8, 30)
  view.icon:SetScript("OnEnter", function(self) UI.ShowItem(self, TP.Link(tostring(chosen))) end)
  view.buy = UI.Quiet(UI.Push(right, "Buy", RIGHT - 54, -9, 46, function()
    TP.BuyThis((TP.Thing(tostring(chosen))) or TP.Reagent(chosen).name)
  end))
  UI.Tip(view.buy, "Buy", "Shows it at the auction house.")
  view.name = UI.Label(right, "GameFontNormal", 46, -9, RIGHT - 106)
  view.name:SetHeight(13)
  view.count = UI.Label(right, "GameFontHighlightSmall", 46, -25, RIGHT - 106)
  view.count:SetHeight(12)
  view.words = UI.Label(right, "GameFontHighlightSmall", 9, -46, RIGHT - 18)
  view.words:SetHeight(82)
  view.words:SetJustifyV("TOP")
  view.head = UI.Label(right, "GameFontNormalSmall", 9, -132, RIGHT - 18)

  for index = 1, PLACES do
    local row = CreateFrame("Button", nil, right)

    row:SetPoint("TOPLEFT", 2, -146 - (index - 1) * TALL)
    row:SetWidth(RIGHT - 4)
    row:SetHeight(TALL - 1)
    row.back = row:CreateTexture(nil, "BACKGROUND")
    row.back:SetAllPoints()

    local lit = row:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(1, 0.75, 0.35, 0.16)
    lit:SetAllPoints()
    row.zone = UI.Label(row, "GameFontHighlightSmall", 7, -2, RIGHT - 90)
    row.zone:SetHeight(12)
    row.chance = UI.Label(row, "GameFontHighlightSmall", RIGHT - 84, -2, 72, "RIGHT")
    row.names = UI.Label(row, "GameFontHighlightSmall", 7, -14, RIGHT - 76)
    row.names:SetHeight(12)

    local function Go()
      if row.place.made then
        TP.PickReagent(row.place.made)
      else
        place = row.place
        TP.GoFarm(chosen, place)
      end
    end

    -- the whole line can be clicked, and the button says what that does
    row.go = UI.Flat(row, RIGHT - 64, -12, 52, Go)
    row.go:SetHeight(14)
    row:SetScript("OnClick", function()
      Go()
      TP.Changed()
    end)
    UI.Tip(row, function() return row.place and row.place.zone end, function()
      local one = row.place

      return one.made and "A click shows where to get it." or (one.stops and format("A round of %d stops. The zone has %d places where it can be, and only some of them have one at a time.", #one.stops, one.many) or one.drop and format(
        "%s has it %s.", one.names, TP.Often(one.drop)) or format("%s.\n\nLevel %s, about %d of them close together%s.", one.names, one.low == one.high and one.low or one.low .. "-" .. one.high,
        one.many, one.chance > 0 and format(", and %s of them have it", Percent(one.chance)) or "")) .. (one.hard and "\n\nThat's too hard for your level." or "") .. (TP.CanLead(chosen)
        and "\n\nA click: the hand leads you there." or one.file and "\n\nA click shows it on the map." or "")
    end)
    view.rows[index] = row
  end

  return frame
end

-- tracks the picked one, or takes it off
function TP.TrackThis()
  if chosen then
    local ok, why = TP.Track(chosen, not TP.Tracked(chosen), tonumber(view.goal:GetText()))

    if not ok then
      TP.Tell(why, true)
    end
  end
end

-- bar, main: what the views of the page share
function TP.RefreshReagents(bar, main)
  local list, there = Things(), false

  if not view.goal then
    view.goal = UI.Count(bar, TP.WIDE - 206, -14, 42, 4, function(words)
      local one = TP.Tracked(chosen)

      -- a new number counts at once for one that you track already
      if one and view.goalFor == chosen then
        one.goal = tonumber(words) and tonumber(words) > 0 and tonumber(words) or nil
      end
    end)
    view.goal.hint:SetText("any")
    view.many = UI.Label(bar, "GameFontHighlightSmall", TP.WIDE - 268, -19, 56, "RIGHT")
    view.many:SetText("How many")
    UI.Tip(view.goal, "How many do you want?", "In all, with what you have already. It tells you when that's enough. Leave it empty for as many as you like.")
  end

  for index, button in ipairs(view.kinds) do
    local one = Kinds()[index]

    UI.Show(button, one)

    if one then
      local many = one.key == "track" and #TP.TrackList() or one.key == "queue" and #TP.QueueNeeds() or #one.things

      button.key = one.key
      button.icon:SetTexture("Interface\\Icons\\" .. one.icon)
      button:Paint(format("%s %s%s|r", one.title, UI.GREY, many > 0 and many or ""), text == "" and kind == one.key and "chosen")
    end
  end

  for _, one in ipairs(list) do
    if one.id == chosen then
      there, view.list.selected = true, one
    end
  end

  if not there then
    chosen, place, view.list.selected = list[1] and list[1].id, nil, list[1]
  end

  view.list:Set(list)
  view.none:SetText(list[1] and "" or text ~= "" and "Nothing has that in its name." or kind == "track" and "Nothing yet. Pick a reagent and press \"Track it\", then it stays in view on your screen."
    or kind == "queue" and "Your queue is empty, or it has everything." or "")
  UI.Show(view.right, chosen)
  UI.Show(view.goal, chosen)
  UI.Show(view.many, chosen)
  UI.Show(main, chosen)

  if not chosen then
    return bar:Write("Reagents", "Where to get them, and how many you have.", "", "Interface\\Icons\\INV_Misc_Bag_10")
  end

  local name, quality = TP.Thing(tostring(chosen))
  local thing, words = TP.Reagent(chosen), TP.ReagentWords(chosen)
  local bags, banks = TP.Have(chosen)
  local tracked, places = TP.Tracked(chosen), TP.ReagentPlaces(chosen)
  local price, vendor = TP.MaterialCost(chosen)
  local from = words and words.made

  -- what it's made of comes first
  if from then
    places = { { made = from, zone = TP.Reagent(from).name, names = format("You have %d", (TP.Have(from)) + select(2, TP.Have(from))) } }
  end

  if view.goalFor ~= chosen then
    view.goalFor = nil
    view.goal:SetText(tracked and tracked.goal or "")
    view.goalFor = chosen
  end

  name = name or thing and thing.name or "Item " .. chosen
  view.icon.icon:SetTexture(TP.Icon(chosen) or "Interface\\Icons\\INV_Misc_QuestionMark")
  view.name:SetText(TP.Colored(name, quality))
  view.count:SetText(format("%s%s%s", bags == 0 and banks == 0 and "You have none" or format("You have %d", bags + banks), banks > 0 and format(", %d in your banks", banks) or "", price and format(
    "  %s%s %s each|r", UI.GREY, vendor and "vendors:" or "auctions:", TP.Coins(price)) or ""))
  view.words:SetText(words and format("%s\n%s%s|r%s", words.words, UI.GREY, words.use, words.note and "\n" .. words.note or "") or vendor and "Vendors sell it." or places[1] and
    "The first place below brings the most at your level." or "I don't know yet where this one comes from.")
  view.head:SetText(places[1] and (from and "Made from" or words and places[1].stops and "The best rounds" or places[1].drop and "Who drops it" or "The best places") or "")

  for index, row in ipairs(view.rows) do
    local one = places[index]

    UI.Show(row, one)

    if one then
      local color = one.hard and UI.GREY or ""

      row.place = one
      row.back:SetTexture(1, 1, 1, one == place and 0.1 or index % 2 == 0 and 0.035 or 0)
      row.zone:SetText(color .. one.zone .. (one.low and format(" %s%s|r", UI.GREY, one.low == one.high and one.low or one.low .. "-" .. one.high) or ""))
      row.chance:SetText(color .. (one.stops and "" or Percent(one.chance or 0)))
      row.go:Paint(one.made and "Look" or TP.CanLead(chosen) and "Lead me" or "Map")
      UI.Show(row.go, one.made or one.file or TP.CanLead(chosen))
      row.names:SetText(UI.GREY .. (one.stops and format("%d stops, %d places for it", #one.stops, one.many) or Short(one.names)) .. "|r")
    end
  end

  bar.note:SetWidth(340)
  bar:Write(tracked and format("Tracking %s", name) or name, tracked and (tracked.goal and format("Until you have %d in all.", tracked.goal) or "As many as you like.")
    or "Track it, and it stays in view on your screen with what you have.", "", TP.Icon(chosen))
  main:SetText(tracked and "Stop tracking" or "Track it")
  UI.Enable(main, true)
end

-- opens on an item, or on the group with that name
function TP.PickReagent(id)
  local wanted = tonumber(id)

  if wanted then
    chosen, place = wanted, nil

    for _, group in ipairs(TP.ReagentGroups()) do
      for _, thing in ipairs(group.things) do
        if thing.id == wanted then
          kind = group.key
        end
      end
    end
  elseif id then
    kind = id
  end
end

-- the other views of the page have the bar for themselves
function TP.HideReagents()
  if view.goal then
    UI.Show(view.goal, false)
    UI.Show(view.many, false)
  end
end

function TP.ReagentParts()
  return view.side, view.box, view.right
end
