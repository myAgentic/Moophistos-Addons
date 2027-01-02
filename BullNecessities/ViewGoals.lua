-- Goals for the skill tree: what you want after your own steps, one after the other. You pick it by name, and Tree.lua finds the way there and buys everything
-- that's in front of it.

local _, BN = ...

local UI = BN.UI
local format = string.format

local WIDE, HIGH = 470, 384
local MOST, ROWS, LINE = 6, 8, 21

local Tree = BN.Tree
local popup
local words = ""

-- "1.2M ashes", with everything that's in front of it. Working it out takes a moment, so that's only done for those that show.
local function Price(id)
  return Tree.PriceOf(id, true) or "you have it"
end

local function Refresh()
  if not popup or not popup:IsShown() then
    return
  end

  local goals, list = {}, {}

  for index, id in ipairs(Tree.Goals()) do
    local name, icon, spell = Tree.Node(id)

    goals[index] = { id = id, place = index, name = name, icon = icon, spell = spell }
  end

  popup.goals:Set(goals, Tree.Ready() and "Nothing yet. Click something below." or "Open your skill tree once, then I can read it.")

  for _, one in ipairs(Tree.Wishes(words)) do
    one.tip = one.endless and "This one never ends. It gets every ash that's left, so it stays last." or "A click makes it a goal."
    list[#list + 1] = one
  end

  popup.list:Set(list, words ~= "" and "Nothing has this name." or "")
  popup.count:SetText(format("%d of %d", #goals, MOST))
end

local function Build()
  popup = UI.Popup("BullNecessitiesGoals", WIDE, HIGH)
  UI.Line(popup, "GameFontNormalLarge", 20, -16, 300):SetText("Goals for your skill tree")
  popup.count = UI.Line(popup, "GameFontHighlightSmall", WIDE - 160, -20, 104, "RIGHT")
  MooSkin.Ink(popup.count, "soft")

  local close = UI.Button(popup, "", 0, 0, 22, function() popup:Hide() end, "quiet", 22)

  UI.Corner(close, -14, -12)
  UI.Art(close, "Cross", 5, -5, 12, 12, "OVERLAY")

  local text = UI.Label(popup, "GameFontHighlightSmall", 20, -40, WIDE - 40)

  text:SetText("They come after your own steps, the first one first, with everything that's in front of them. What's bought becomes a part of your steps.")
  text:SetHeight(26)
  MooSkin.Ink(text, "soft")

  local box = UI.Box(popup, 18, -70, WIDE - 36, MOST * LINE + 2)

  popup.goals = UI.List(box, 1, -1, WIDE - 38, MOST, LINE, function(row)
    row.icon = UI.Icon(row, 6, -3, 15)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 200)
    row.cost = UI.Line(row, "GameFontHighlightSmall", 232, -5, 130, "RIGHT")
    row.up = UI.Button(row, "", 370, -2, 17, function() Tree.GoalUp(row.item.id) end, "quiet", 17)
    UI.Art(row.up, "Up", 3, -3, 11, 11, "OVERLAY")
    UI.Tip(row.up, "Earlier", "One place up.")
    row.off = UI.Button(row, "", 392, -2, 17, function() Tree.Unwant(row.item.id) end, "quiet", 17)
    UI.Art(row.off, "Cross", 3, -3, 11, 11, "OVERLAY")
    UI.Tip(row.off, "Take it off")
  end, function(row, one)
    row.icon:SetTexture(one.icon)
    row.name:SetText(UI.GREY .. one.place .. "|r  " .. one.name)
    row.cost:SetText(UI.GREY .. BN.Tongue(Price(one.id)) .. "|r")
    UI.Show(row.up, one.place > 1)
  end)

  popup.input = UI.Input(popup, 20, -206, 250, 40, "Search by name", function(value)
    words = value
    Refresh()
  end)

  local below = UI.Box(popup, 18, -232, WIDE - 36, ROWS * LINE + 2 - LINE * 2)

  popup.list = UI.List(below, 1, -1, WIDE - 38, ROWS - 2, LINE, function(row)
    row.icon = UI.Icon(row, 6, -3, 15)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 230)
    row.cost = UI.Line(row, "GameFontHighlightSmall", 262, -5, 146, "RIGHT")
  end, function(row, one)
    row.icon:SetTexture(one.icon)
    row.name:SetText(one.name .. (one.endless and UI.GREY .. "  " .. BN.Tongue("endless") .. "|r" or ""))
    row.cost:SetText(UI.GREY .. BN.Tongue(Price(one.id)) .. "|r")
  end, function(one)
    local ok, why = Tree.Want(one.id)

    if not ok then
      BN.Say(why)
    end
  end)
  UI.Line(popup, "GameFontHighlightSmall", 20, 24 - HIGH, WIDE - 40, "RIGHT"):SetText(UI.GREY .. "With an idea from Alandessa|r")
end

function BN.ShowGoals()
  if not popup then
    Build()
  end

  Tree.Wake()
  popup:Show()
  Refresh()
end

BN.View(Refresh)
