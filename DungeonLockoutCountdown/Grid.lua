-- A list that has several things next to each other: tiles in columns, with a bar at the right and the wheel. It works like UI.List in Widgets.lua: grid.items, grid:Set(items, empty,
-- fromStart), and grid.selected for the one with the golden background.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min

local BAR = 10                          -- room for the bar at the right

-- build(tile) makes what's on a tile, paint(tile, item) fills it, and onClick(item, which, tile) is a click on one
function UI.Grid(parent, x, y, width, columns, rows, height, build, paint, onClick)
  local grid = CreateFrame("Frame", nil, parent)
  local wide = floor((width - BAR) / columns)

  grid:SetPoint("TOPLEFT", x, y)
  grid:SetWidth(width)
  grid:SetHeight(rows * height)
  grid.items, grid.first, grid.tiles, grid.columns = {}, 1, {}, columns
  -- so many lines by itself, and a longer window adds some, see Long.lua
  grid.base, grid.count, grid.high = rows, rows, height
  grid.empty = UI.Label(grid, "GameFontHighlightSmall", 40, -30, width - 80, "CENTER")
  grid.empty:SetTextColor(0.7, 0.65, 0.72)

  local bar = CreateFrame("Slider", nil, grid)

  bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetWidth(8)
  bar:SetHeight(rows * height - 2)
  bar:SetOrientation("VERTICAL")
  MooSkin.Thumb(bar, BN.ART .. "Thumb")
  bar:GetThumbTexture():SetWidth(8)
  bar:GetThumbTexture():SetHeight(28)
  bar:SetValueStep(1)
  bar:SetMinMaxValues(1, 1)
  bar:SetValue(1)

  -- the last line that can stand at the top
  local function Last()
    return max(1, ceil(#grid.items / columns) - rows + 1)
  end

  local function Draw()
    for index, tile in ipairs(grid.tiles) do
      local item = index <= columns * rows and grid.items[(grid.first - 1) * columns + index] or nil

      tile.item = item
      UI.Show(tile, item)

      if item then
        local picked = grid.selected ~= nil and grid.selected == item

        if picked and not tile.chosen then
          tile.chosen = UI.Picked(tile, "BACKGROUND", height, height > 48)
        end

        if tile.chosen then
          UI.Show(tile.chosen, picked)
        end

        paint(tile, item)
      end
    end

    UI.Show(bar, Last() > 1)
  end

  local function Tile(index)
    local tile = CreateFrame("Button", nil, grid)
    local column, row = (index - 1) % columns, floor((index - 1) / columns)

    tile:SetPoint("TOPLEFT", column * wide, -row * height)
    tile:SetWidth(wide)
    tile:SetHeight(height)
    tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    UI.Row(tile, "HIGHLIGHT", height, "veil")
    build(tile)
    UI.Mouse(tile, onClick)
    tile:Hide()                         -- until there's something to put into it
    grid.tiles[index] = tile
  end

  for index = 1, columns * rows do
    Tile(index)
  end

  bar:SetScript("OnValueChanged", function(_, value)
    local first = floor(value + 0.5)

    if first ~= grid.first then
      grid.first = first
      Draw()
    end
  end)
  grid:EnableMouseWheel(true)
  grid:SetScript("OnMouseWheel", function(_, turn) bar:SetValue(max(1, min(Last(), grid.first - turn))) end)

  -- so many lines more than it was made with
  function grid:More(lines)
    if rows ~= self.base + max(0, lines) then
      rows = self.base + max(0, lines)
      self.count = rows

      for index = #self.tiles + 1, columns * rows do
        Tile(index)
      end

      self:SetHeight(rows * height)
      bar:SetHeight(rows * height - 2)
      self:Set(self.items, self.empty:GetText())
    end
  end

  -- shows these. The place in the list stays as long as it is one. empty: what it says when there's nothing
  function grid:Set(items, empty, fromStart)
    self.items = items

    local first = fromStart and 1 or max(1, min(self.first, Last()))

    bar:SetMinMaxValues(1, Last())
    UI.Knob(bar, rows, ceil(#items / columns))
    self.first = first
    bar:SetValue(first)
    self.first = first
    self.empty:SetText(items[1] and "" or empty or "")
    Draw()
  end

  return grid
end
