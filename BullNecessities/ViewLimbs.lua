-- The lists of the skill tree's simple way. At the right of the map: every branch with what's still missing on it, and below that what there is on the one
-- that was clicked last. And the Endless ones, which have a list of their own instead of a map.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree, Skin = BN.UI, BN.Tree, MooSkin
local format = string.format

local ROWS, LINE = 7, 34                -- the branches
local PARTS, STEP = 7, 20               -- what there is on one of them
local ENDLESS, HIGH = 11, 38            -- the Endless ones
local NAMES = 12                        -- so many lines are enough for a tooltip
local BULK = 10                         -- ranks with one click

local function Far(state)
  return format(state.left == 0 and UI.GREEN .. "%d/%d|r" or "%d/%d", state.have, state.all)
end

-- The tooltip of a branch, on the map and in the list
function UI.LimbTip(tooltip, state)
  local parts = Tree.LimbParts(state.limb)
  local count = 0

  tooltip:AddLine(Tree.LimbName(state.limb), 1, 0.82, 0.4, 1)

  for _, part in ipairs(parts) do
    if count < NAMES then
      local one = Tree.PartState(part)

      count = count + 1
      tooltip:AddDoubleLine(part.name, Far(one), 0.85, 0.8, 0.88, 1, 1, 1)
    end
  end

  if #parts > count then
    tooltip:AddLine(BN.Speak("and %d more", #parts - count), 0.65, 0.6, 0.68)
  end

  if state.left == 0 then
    tooltip:AddLine(BN.Tongue("You have all of it."), 0.56, 0.88, 0.63)
    return
  end

  tooltip:AddLine(" ")
  tooltip:AddLine(BN.Speak("Everything that's missing up to its end: %s for %s.", BN.Tongue(BN.Plural(state.missing, "step")), Tree.Priced(state.cost)), 1, 1, 1, 1)
  tooltip:AddLine(BN.Tongue(state.picked >= state.left and "It's picked. Click: take it off again." or "Click: pick all of it. Nothing is bought by that."), 0.5, 0.84, 1, 1)
end

local function Build(row)
  row.icon = UI.Icon(row, 4, -4, 25)
  row.name = UI.Line(row, "GameFontHighlightSmall", 36, -4, row:GetWidth() - 36 - 62)
  row.far = UI.Line(row, "GameFontHighlightSmall", row:GetWidth() - 66, -4, 52, "RIGHT")
  row.cost = UI.Line(row, "GameFontHighlightSmall", 36, -17, row:GetWidth() - 36 - 14)
  row.bar = UI.Bar(row, 36, -(LINE - 3), row:GetWidth() - 36 - 14, 2)
end

local function Paint(row, one)
  local parts = Tree.LimbParts(one.limb)

  row.icon:SetTexture(parts[1] and parts[1].icon)
  row.icon:SetVertexColor(one.left == 0 and 0.6 or 1, one.left == 0 and 0.6 or 1, one.left == 0 and 0.6 or 1)
  BN.Verbatim(row.name, Tree.LimbName(one.limb))
  row.far:SetText(Far(one))
  row.bar:Set(one.all > 0 and one.have / one.all or 0)

  if one.left == 0 then
    row.cost:SetText(UI.GREEN .. BN.Tongue("You have all of it.") .. "|r")
  elseif one.picked >= one.left then
    row.cost:SetText("|cffffffff" .. BN.Tongue("Picked") .. ":|r " .. Tree.Priced(one.cost))
  elseif one.picked > 0 then
    row.cost:SetText("|cffffffff" .. BN.Speak("%d of %d picked", one.picked, one.left) .. ":|r " .. Tree.Priced(one.cost))
  else
    row.cost:SetText(Tree.Priced(one.cost))
  end
end

local function BuildPart(row)
  row.tick = UI.Art(row, "Tick", 4, -4, 12, 12, "OVERLAY")
  Skin.Fill(row.tick, "goldink")
  row.icon = UI.Icon(row, 20, -2, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 42, -4, 118)
  row.far = UI.Line(row, "GameFontHighlightSmall", 162, -4, 34, "RIGHT")
  row.cost = UI.Line(row, "GameFontHighlightSmall", 202, -4, row:GetWidth() - 202 - 13, "RIGHT")
end

local function PaintPart(row, item)
  local one = item.state

  UI.Show(row.tick, one.left > 0 and one.picked >= one.left)
  row.icon:SetTexture(item.part.icon)
  BN.Verbatim(row.name, item.part.name)
  row.far:SetText(Far(one))
  row.cost:SetText(one.left > 0 and Tree.Priced(one.cost) or "")
end

-- hover(limb): the mouse is on it, or on none. pick(ids, state, which): a click on these nodes
function UI.Limbs(parent, x, y, width, hover, pick)
  local view = CreateFrame("Frame", nil, parent)
  local under = 18 + ROWS * LINE + 2

  view:SetPoint("TOPLEFT", x, y)
  view:SetWidth(width)
  view:SetHeight(under + 24 + PARTS * STEP + 2)
  view.title = UI.Line(view, "GameFontNormalSmall", 2, -2, width - 4)

  view.list = UI.List(UI.Box(view, 0, -18, width, ROWS * LINE + 2, 0.9, 0.4), 1, -1, width - 2, ROWS, LINE, Build, Paint, function(item, which)
    view.limb = item.limb
    pick(item.limb.nodes, item, which)
  end)

  for _, row in ipairs(view.list.rows) do
    row:HookScript("OnEnter", function(self) hover(self.item and self.item.limb) end)
    row:HookScript("OnLeave", function() hover(nil) end)
  end

  view.what = UI.Line(view, "GameFontNormalSmall", 2, -under - 8, width - 4)
  view.parts = UI.List(UI.Box(view, 0, -under - 24, width, PARTS * STEP + 2, 0.9, 0.4), 1, -1, width - 2, PARTS, STEP, BuildPart, PaintPart, function(item, which)
    pick(item.part.ids, item.state, which)
  end)
  -- in a longer window the list above it gets the room
  view.parts.still = true

  -- fits: a branch only shows when this says so
  function view:Set(kind, fits)
    local list, chosen = {}, nil

    for _, state in ipairs(Tree.LimbStates(kind)) do
      if not fits or fits(state.limb) then
        list[#list + 1] = state
        state.hover = state.hover or function(tooltip) UI.LimbTip(tooltip, state) end
        chosen = state.limb == self.limb and state or chosen
      end
    end

    chosen = chosen or list[1]
    self.title:SetText("The branches, the cheapest one first")
    self.list.selected = chosen
    self.list:Set(list, not Tree.Ready() and "" or fits and "Nothing has these words." or "There's nothing here.")

    local parts = {}

    for index, part in ipairs(chosen and Tree.LimbParts(chosen.limb) or {}) do
      local state = Tree.PartState(part)

      parts[index] = { part = part, state = state, spell = part.spell, tip = state.left == 0 and "You have all of it." or state.picked >= state.left and "It's picked. Click: take it off again." or
        "Click: pick only this, with everything in front of it." }
    end

    BN.Verbatim(self.what, chosen and BN.Speak("On this branch: %s", Tree.LimbName(chosen.limb)) or "")
    self.parts:Set(parts, "", self.last ~= (chosen and chosen.limb))
    self.last = chosen and chosen.limb
  end

  return view
end

-- One row of the Endless ones, with its own buttons
local function BuildEndless(said)
  return function(row)
    local wide = row:GetWidth()
    local at = wide - 12 - 190

    local function Add(count)
      return function()
        local ok, why = Tree.Choose(row.item.id, count)

        said(not ok and why or nil)
      end
    end

    row.icon = UI.Icon(row, 6, -5, 28)
    row.name = UI.Line(row, "GameFontNormalSmall", 42, -6, 330)
    row.gives = UI.Line(row, "GameFontHighlightSmall", 42, -20, at - 42 - 172)
    Skin.Ink(row.gives, "soft")
    row.rank = UI.Line(row, "GameFontHighlightSmall", at - 166, -6, 154, "RIGHT")
    row.cost = UI.Line(row, "GameFontHighlightSmall", at - 166, -20, 154, "RIGHT")
    row.lock = UI.Art(row, "Lock", at, -13, 12, 12, "OVERLAY")
    Skin.Fill(row.lock, "faint")
    row.less = UI.Button(row, "-1", at, -8, 34, function() Tree.Unchoose(row.item.id) said(nil) end, "quiet", 22)
    UI.Tip(row.less, "One rank less", "Takes one off that's only picked. With Shift all of them. What you've bought stays.")
    row.less:SetScript("OnClick", function()
      Tree.Unchoose(row.item.id, IsShiftKeyDown() and true or false)
      said(nil)
    end)
    row.one = UI.Button(row, "+1", at + 38, -8, 40, Add(1), "plain", 22)
    row.ten = UI.Button(row, "+" .. BULK, at + 82, -8, 46, Add(BULK), "plain", 22)
    row.most = UI.Button(row, "Max", at + 132, -8, 56, Add("all"), "plain", 22)
    UI.Tip(row.most, "Max", function()
      return row.item and row.item.can > 0 and BN.Speak("As many as you can pay after what's picked already: %d.", row.item.can) or "You can't pay for the next rank yet."
    end)
  end
end

local function PaintEndless(row, one)
  row.icon:SetTexture(one.icon)
  BN.Verbatim(row.name, one.name)
  row.gives:SetText(one.gives and BN.Speak("Each rank: %s", one.gives) or one.spell and BN.SpellText(one.spell) or "")
  row.rank:SetText(BN.Speak("Rank %d", one.rank) .. (one.picked > 0 and " |cffffffff+" .. one.picked .. "|r" or ""))
  row.cost:SetText(one.cost and BN.Speak("The next one: %s", Tree.Priced({ [one.currency] = one.cost })) or UI.GREEN .. BN.Tongue("You have all of it.") .. "|r")
  UI.Show(row.lock, one.why)
  -- what can't be had yet is pale
  row.icon:SetAlpha(one.why and 0.55 or 1)

  for _, button in ipairs({ row.one, row.ten, row.most }) do
    UI.Show(button, one.cost and not one.why)
  end

  UI.Show(row.less, one.picked > 0)
  row.most:Usable(one.can > 0)
end

-- said(why): a click did nothing, and why, or nil
function UI.Endless(parent, x, y, width, said)
  local box = UI.Box(parent, x, y, width, ENDLESS * HIGH + 2, 0.9, 0.5)

  box.list = UI.List(box, 1, -1, width - 2, ENDLESS, HIGH, BuildEndless(said), PaintEndless)

  function box:Refresh()
    local list = Tree.EndlessList()

    for _, one in ipairs(list) do
      -- the row only has a lock, and the line above says when they open
      one.tip = one.why or "It never ends. Click +1, +10 or Max, and buy them below."
    end

    self.list:Set(list, Tree.Ready() and "There are none for you yet." or "")
  end

  return box
end
