-- A view of the page Professions: what has a cooldown, for all of your characters, and what can be taken apart or opened. See Cooldowns.lua.

local _, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format = string.format

local LEFT, GAP = 412, 8
local RIGHT = TP.WIDE - LEFT - GAP
local WORDS = { ore = "Prospect", herb = "Mill", open = "Open" }

local view = {}

function TP.BuildCooldowns(page)
  local frame = CreateFrame("Frame", nil, page)

  frame:SetAllPoints()
  view.frame = frame

  local left, right = UI.Box(frame, 0, -26, LEFT, 290), UI.Box(frame, LEFT + GAP, -26, RIGHT, 290)

  view.left, view.right = left, right

  for _, one in ipairs({ { "Once a day, or less often", 26, 190 }, { "Character", 222, 86 }, { "Ready", 306, 92, "RIGHT" } }) do
    UI.Head(left, one[2], -7, one[3], one[4]):SetText(one[1])
  end

  view.list = UI.List(left, 1, -23, LEFT - 2, 12, 22, { { 26, 192 }, { 222, 86 }, { 306, 90, "RIGHT" } }, function(row, one)
    local color = RAID_CLASS_COLORS[one.class or ""]

    row.icon:SetTexture(select(3, GetSpellInfo(one.spell)) or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.text[1]:SetText((one.own and "" or UI.GREY) .. one.name .. (one.own and "" or "|r"))
    row.text[2]:SetText((color and format("|cff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255) or UI.GREY) .. one.who .. "|r")
    row.text[3]:SetText(one.left and UI.GREY .. TP.Until(one.left) .. "|r" or one.short and UI.ORANGE .. "no materials|r" or UI.GREEN .. "ready|r")
  end, function(one, which)
    if which == "LeftButton" and one.own and not one.left then
      TP.QueueSlow(one)
      TP.ShowQueue(true)
    end
  end)
  view.none = MooSkin.Ink(UI.Label(left, "GameFontHighlightSmall", 40, -112, LEFT - 80, "CENTER"), "soft")

  UI.Head(right, 26, -7, 108):SetText("Take it apart")
  UI.Head(right, 134, -7, 34, "RIGHT"):SetText("Bags")

  view.apart = UI.List(right, 1, -23, RIGHT - 2, 11, 22, { { 26, 112 }, { 138, 30, "RIGHT" }, { 172, RIGHT - 192, "RIGHT" } }, function(row, one)
    if not row.covered then
      row.covered = true
      UI.Cover(row, function() return row.item and row.item.macro end, TP.LootThis)
    end

    row.icon:SetTexture(TP.Icon(one.item))
    row.text[1]:SetText(TP.Colored(one.name, select(2, TP.Thing(tostring(one.item)))))
    row.text[2]:SetText(one.count)
    row.text[3]:SetText(one.macro and WORDS[one.kind] or UI.GREY .. one.brief .. "|r")
  end)
  view.nothing = MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 24, -112, RIGHT - 48, "CENTER"), "soft")
  MooSkin.Ink(UI.Label(right, "GameFontHighlightSmall", 10, -271, RIGHT - 20, "RIGHT"), "faint"):SetText("With ideas from Alandessa")

  return frame
end

-- bar, main: the bar at the bottom and its big button, which all views of this page share
function TP.RefreshCooldowns(bar, main)
  local all, ready, apart = TP.Cooldowns(), TP.ReadyCrafts(), TP.TakeApart()
  local names, waits, making = {}, nil, TP.Making()

  for _, one in ipairs(all) do
    waits = waits or one.left and one or nil
    one.tipTitle = one.name
    one.tip = format("%s, %s\n\n%s", TP.Trade(one.trade) and TP.Trade(one.trade).title or "?", one.who, one.left and format("Ready again in %s.", TP.Until(one.left)) or one.own and
      (one.short and "Its materials are missing. A click puts it into the queue, and that shows what you need." or "A click puts it into the queue.") or "Log in with this character to make it.")
  end

  for _, one in ipairs(ready) do
    names[#names + 1] = one.name
  end

  for _, one in ipairs(apart) do
    one.tipTitle = one.name
    one.tip = one.macro and (one.kind == "open" and "Click: opens one. What's in it goes into your bags." or format("Click: %s five of them. Click again for the next five. What comes out goes into your bags.",
      one.kind == "ore" and "prospects" or "mills")) or format("Not yet: %s.", one.why)
  end

  view.list:Set(all)
  view.apart:Set(apart)
  view.none:SetText(all[1] and "" or "Nothing with a cooldown yet. Press \"Read my professions\" on the page Recipes, with each of your characters once.")
  view.nothing:SetText(apart[1] and "" or "Ore for a jewelcrafter, herbs for a scribe, and boxes, clams and prisms that can be opened show up here.")

  if making then
    bar:Write(format("Making %s", making.name), making.picks and not making.started and "Now click the item that it goes onto." or format("%d of %d done", making.made, making.all), "", nil)
    main:SetText("Stop")
    UI.Enable(main, true)
  else
    bar:Write(ready[1] and format("%s ready", TP.Plural(#ready, "craft is", "crafts are")) or waits and format("Next: %s", waits.name) or "Nothing is ready", ready[1] and table.concat(names, ", ") or waits and
      format("%s, in %s", waits.who, TP.Until(waits.left)) or "As soon as something is, it shows up here.", "", select(3, GetSpellInfo((ready[1] or waits or {}).spell or 0)) or "Interface\\Icons\\INV_Misc_PocketWatch_01")
    main:SetText(ready[1] and #ready > 1 and "Make them" or "Make it")
    UI.Enable(main, ready[1] and (not TP.ReadingTrades() or TP.ReadingTrades().more))
  end
end

-- the big button: all that's ready goes into the queue, and the first one gets made. Returns false and why not.
function TP.MakeSlow()
  if TP.QueueSlow() < 1 then
    return false, "Nothing is ready."
  end

  TP.ShowQueue(true)

  return TP.CraftNext()
end

-- what a walkthrough can point at
function TP.CooldownParts()
  return view.left, view.right
end
