-- The three talent trees, small enough for the window: a picture for each talent, and next to it how many points a build wants there.

local _, BN = ...

local UI = BN.UI
local floor = math.floor
local format, match = string.format, string.match

local HEAD, ROW, COLUMN, SIZE = 14, 17, 36, 15
local ROWS, COLUMNS = 11, 4

-- onClick(tab, place, way): somebody wants one point more (1) or less (-1). trees:Set(want, have, editing) draws them: want and have are points for
-- each talent, and without have it's somebody else's build.
function UI.Trees(parent, x, y, width, onClick)
  local view = CreateFrame("Frame", nil, parent)
  local wide = floor(width / 3)
  local heads, spots = {}, {}
  local want, have, editing

  view:SetPoint("TOPLEFT", x, y)
  view:SetWidth(width)
  view:SetHeight(HEAD + ROWS * ROW)

  for tab = 1, 3 do
    heads[tab] = UI.Line(view, "GameFontHighlightSmall", (tab - 1) * wide, -1, wide, "CENTER")

    if tab > 1 then
      local line = view:CreateTexture(nil, "BORDER")

      line:SetTexture(0.91, 0.6, 0.29, 0.25)
      line:SetPoint("TOPLEFT", (tab - 1) * wide, -2)
      line:SetWidth(1)
      line:SetHeight(HEAD + ROWS * ROW - 4)
    end
  end

  local function Words(tab, place, talent)
    local wants, has = want[tab][place], have and have[tab][place]
    local text

    if not has then
      text = wants > 0 and format("%d of %d points", wants, talent.most) or "Not in this build"
    elseif wants > 0 then
      text = format("This build wants %d, you have %d.", wants, has)
    else
      text = has > 0 and format("You have %d here, this build wants none.", has) or "Not in this build"
    end

    return editing and text .. "\nA click adds a point, a right-click takes one back." or text
  end

  local function Spot(tab, place, talent)
    local spot = CreateFrame("Button", nil, view)

    spot:SetPoint("TOPLEFT", (tab - 1) * wide + floor((wide - COLUMNS * COLUMN) / 2) + (talent.column - 1) * COLUMN + 2, -HEAD - (talent.row - 1) * ROW)
    spot:SetWidth(COLUMN - 2)
    spot:SetHeight(ROW - 1)
    spot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    spot.icon = UI.Icon(spot, 0, 0, SIZE)
    spot.icon:SetTexture(talent.icon)
    spot.text = UI.Line(spot, "GameFontHighlightSmall", SIZE + 2, -2, COLUMN - SIZE - 4)

    local lit = spot:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.29, 0.25)
    lit:SetAllPoints()
    spot:SetScript("OnClick", function(_, which)
      if editing then
        onClick(tab, place, which == "RightButton" and -1 or 1)
      end
    end)
    spot:SetScript("OnEnter", function(self)
      local id = match(GetTalentLink(tab, talent.index, false, false, GetActiveTalentGroup(false, false) or 1) or "", "talent:(%d+)")

      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")

      -- the game counts ranks from 0 here, and -1 is a talent without points
      if id then
        GameTooltip:SetHyperlink(format("talent:%d:%d", id, want[tab][place] - 1))
      else
        GameTooltip:SetText(talent.name, 1, 0.82, 0.4, 1, 1)
      end

      GameTooltip:AddLine(BN.Tongue(Words(tab, place, talent)), 1, 0.7, 0.28, 1)
      GameTooltip:Show()
    end)
    spot:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return spot
  end

  local function Paint(spot, wants, has)
    local on = wants > 0 or (has or 0) > 0
    local text = ""

    if wants > 0 and has and not editing then
      text = has >= wants and UI.GREEN .. wants .. "|r" or (has > 0 and UI.WHITE or UI.GREY) .. has .. "/" .. wants .. "|r"
    elseif wants > 0 then
      text = UI.WHITE .. wants .. "|r"
    elseif on and not editing then
      text = UI.EMBER .. has .. "|r"
    end

    on = on and (wants > 0 or not editing)
    spot.text:SetText(text)
    spot.icon:SetDesaturated(not on and 1 or nil)
    spot.icon:SetAlpha(on and 1 or editing and 0.5 or 0.3)
  end

  function view:Set(wanted, mine, change)
    want, have, editing = wanted, mine, change

    for tab, tree in ipairs(BN.Talents.Trees()) do
      local all, right = 0, 0

      spots[tab] = spots[tab] or {}

      for place, talent in ipairs(tree) do
        local wants, has = want[tab][place], have and have[tab][place]

        spots[tab][place] = spots[tab][place] or Spot(tab, place, talent)
        Paint(spots[tab][place], wants, has)
        all, right = all + wants, right + math.min(wants, has or 0)
      end

      heads[tab]:SetText(UI.GREY .. tree.name .. "|r  " .. (have and not editing and all > 0 and format("%d of %d", right, all) or all))
    end
  end

  return view
end
