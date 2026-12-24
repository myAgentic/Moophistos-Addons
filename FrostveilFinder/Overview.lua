-- The window with every known spot by continent and zone, and how many of them you opened.

local _, FF = ...

local format, gsub, upper = string.format, string.gsub, string.upper

local WIDTH, PAD, ROW, ROWS = 480, 12, 16, 22
local BAR, MAP, RIGHT = 22, 94, 104     -- width of the scroll bar, the map button and the column next to it
local TOP = -70
local GREY, GREEN = "|cff8a8a8a", "|cff60e070"

local CONTINENTS = { { 0, "Eastern Kingdoms" }, { 1, "Kalimdor" }, { 530, "Outland" }, { 571, "Northrend" } }
-- zones that lie on Outland's map, but not in Outland
local ELSEWHERE = { [47] = 0, [48] = 0, [52] = 0, [53] = 0, [49] = 1, [50] = 1, [51] = 1 }

local window, scroll
local loaded                            -- the spots known when the window was opened; newer ones wait for the next time
local rows, lines = {}, {}
local open = {}                         -- which continents and zones are unfolded

-- the same ones that the first window counts, without what is off your list or hidden as possible
local function Listed(spot)
  local done = FF.db.done[spot.key]

  return not spot.radius and not FF.Wrong(spot) and done ~= 0 and (done or FF.db.possible or FF.Sure(spot))
end

local function Before(one, other)
  local a, b = one.spot, other.spot
  local doneA, doneB = FF.db.done[a.key] ~= nil, FF.db.done[b.key] ~= nil

  if doneA ~= doneB then
    return doneB
  elseif a.kind ~= b.kind then
    return a.kind == "g"
  end

  return a.key < b.key
end

local function Opened(opened, known)
  return format("%s%d of %d opened", opened == known and GREEN or "", opened, known)
end

local function Many(count, kind)
  return count > 0 and format("  %d %s%s", count, FF.WORDS[kind], count == 1 and "" or "s") or ""
end

local function Sign(fold)
  return open[fold] and "- " or "+ "
end

local function AddZone(zone, all, opened)
  local gifts = 0

  for _, entry in ipairs(all) do
    gifts = gifts + (entry.spot.kind == "g" and 1 or 0)
  end

  lines[#lines + 1] = { fold = zone, right = Opened(opened, #all), left = format("   %s%s%s%s%s|r", Sign(zone), zone[2],
    GREY, Many(gifts, "g"), Many(#all - gifts, "p")) }

  if not open[zone] then
    return
  end

  table.sort(all, Before)

  for _, entry in ipairs(FF.Pile(all)) do
    local left = FF.Describe(entry)
    local right = entry.count > 1 and Opened(entry.opened, entry.count) or entry.opened > 0 and "opened" or "not opened"

    if entry.opened == entry.count then
      left = GREY .. gsub(gsub(left, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
    end

    lines[#lines + 1] = { spot = entry.spot, left = "         " .. left, right = right }
  end
end

local function Collect()
  local zones, byZone = {}, {}
  local opened, known = 0, 0

  for _, spot in ipairs(loaded) do
    if Listed(spot) then
      local found = byZone[spot.zone]

      if not found then
        found = { zone = spot.zone, all = {}, opened = 0 }
        byZone[spot.zone] = found
        zones[#zones + 1] = found
      end

      found.all[#found.all + 1] = { spot = spot }
      found.opened = found.opened + (FF.db.done[spot.key] and 1 or 0)
    end
  end

  table.sort(zones, function(one, other) return one.zone[2] < other.zone[2] end)
  wipe(lines)

  for _, continent in ipairs(CONTINENTS) do
    local head = { fold = continent, opened = 0, known = 0 }

    lines[#lines + 1] = head

    for _, found in ipairs(zones) do
      if (ELSEWHERE[found.zone[1]] or found.zone[3]) == continent[1] then
        head.opened, head.known = head.opened + found.opened, head.known + #found.all

        if open[continent] then
          AddZone(found.zone, found.all, found.opened)
        end
      end
    end

    head.left = GREY .. Sign(continent) .. upper(continent[2])
    head.right = head.known > 0 and Opened(head.opened, head.known) or "none known yet"
    opened, known = opened + head.opened, known + head.known
  end

  window.total:SetText(format("You opened %d of %d known spots", opened, known))
end

local function Draw()
  FauxScrollFrame_Update(scroll, #lines, ROWS, ROW)

  local offset = FauxScrollFrame_GetOffset(scroll)

  for index, row in ipairs(rows) do
    local line = lines[index + offset] or {}

    row.fold, row.spot = line.fold, line.spot
    row.left:SetText(line.left or "")
    row.right:SetText(line.right or "")
    row:EnableMouse((line.fold or line.spot) and true or false)

    if line.spot then
      row.map:Show()
    else
      row.map:Hide()
    end
  end
end

local function Refresh()
  Collect()
  Draw()
end

local function Row(index)
  local row = FF.Row(window, TOP - (index - 1) * ROW, WIDTH - 2 * PAD - BAR - MAP, RIGHT)

  row:SetScript("OnClick", function(self, which)
    if self.fold then
      open[self.fold] = not open[self.fold]
    else
      FF.Pick(self.spot, which)
    end

    Refresh()
  end)

  row.map = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
  row.map:SetWidth(MAP - 8)
  row.map:SetHeight(ROW - 1)
  row.map:SetPoint("LEFT", row, "RIGHT", 2, 0)
  row.map:SetNormalFontObject(GameFontNormalSmall)
  row.map:SetHighlightFontObject(GameFontHighlightSmall)
  row.map:SetText("Show on map")
  row.map:SetScript("OnClick", function() FF.ShowOnMap(row.spot) end)

  return row
end

local function Build()
  window = FF.Window("FrostveilFinderOverview", "overview", "Frostveil Finder: all zones", WIDTH, -120, 60)
  window:SetHeight(-TOP + ROWS * ROW + PAD)
  window.total = FF.Text(window, "GameFontHighlightLarge", PAD, -34, WIDTH - 2 * PAD)
  FF.Text(window, "GameFontDisableSmall", PAD, -53, WIDTH - 2 * PAD):SetText("Click a continent or a zone to unfold it, or a spot for the arrow.")

  scroll = CreateFrame("ScrollFrame", "FrostveilFinderOverviewScroll", window, "FauxScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", PAD, TOP)
  scroll:SetPoint("BOTTOMRIGHT", -PAD - BAR, PAD)
  scroll:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, ROW, Draw) end)

  for index = 1, ROWS do
    rows[index] = Row(index)
  end

  -- also when the full screen map closes, so what is new is not loaded here
  window:SetScript("OnShow", Refresh)
end

function FF.ToggleOverview()
  if not window then
    Build()
  end

  if window:IsShown() then
    window:Hide()
  else
    loaded = {}

    for _, list in pairs(FF.spots) do
      for _, spot in ipairs(list) do
        loaded[#loaded + 1] = spot
      end
    end

    window:Show()
  end
end
