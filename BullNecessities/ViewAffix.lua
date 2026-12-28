-- All affixes on one page, as simple as it gets: a list of names in the color of their kind, dropdowns for the kind, the place on the body and what you know, and one
-- button that puts the picked one on something that you wear. It's the first part of the tool Affixes, see PageBelt.lua.

local _, BN = ...

local UI, Gear = BN.UI, BN.Gear
local format, lower = string.format, string.lower

local ROWS, HIGH = 10, 20
local TOP = 5

local KNOWN = { { "all", "All" }, { "yes", "I know" }, { "no", "Not learned yet" }, { "worn", "On my gear" }, { "build", "In my build" } }

local sort, place, known, text = 0, 0, nil, ""
local picked, target                    -- the family, and the slot that it goes to

local function Fits(affix, slot)
  for _, one in ipairs(Gear.PLACES) do
    if one[1] == slot then
      return string.find(one[3], tostring(affix.sort), 1, true) ~= nil
    end
  end

  return false
end

-- the places for a dropdown
local function Places()
  local list = { { 0, "Any place" } }

  for _, one in ipairs(Gear.PLACES) do
    list[#list + 1] = { one[1], one[2] }
  end

  return list
end

-- where the picked one can go: places that take its kind and have something in them
local function Targets(affix)
  local list = {}

  for _, one in ipairs(affix and Gear.PLACES or {}) do
    local worn = Gear.Worn(one[1])

    if worn and Fits(affix, one[1]) then
      local has = worn.affix and BN.Affix(worn.affix)

      list[#list + 1] = { one[1], format("%s: %s%s", one[2], worn.double and "x2, " or "", has and format("has %s %s", has.name, BN.ROMAN[worn.rank] or "") or "free") }
    end
  end

  return list
end

local function Items()
  local list, worn = {}, BN.WornAffixes()
  local build, wanted = BN.Build(), {}

  for _, family in ipairs(build and build.affixes or {}) do
    wanted[family] = true
  end

  for _, affix in ipairs(BN.Affixes()) do
    local rank, on = BN.LearnedAffix(affix.family), worn[affix.family]

    if BN.AffixFits(affix, BN.class) and (sort == 0 or affix.sort == sort) and (place == 0 or Fits(affix, place)) and (text ~= "" or known == "all" or known == "yes" and rank or known == "no" and not rank or
      known == "worn" and on or known == "build" and wanted[affix.family]) and (text == "" or string.find(lower(affix.name .. " " .. affix.what), lower(text), 1, true)) then
      list[#list + 1] = { affix = affix, rank = rank, on = on, wanted = wanted[affix.family], tipTitle = affix.name, tip = format("%s. %s%s", BN.Kind(affix.sort), rank and format("You know rank %s: %s.", BN.ROMAN[
        rank] or rank, BN.AffixWords(affix, rank)) or "Learn it from old gear that has it.", (rank or 0) < TOP and format("\n\nRank V: %s.", affix.what) or "") .. "\n\n" ..
        BN.Tongue(BN.Drops.Line(affix) or "") }
    end
  end

  return list
end

-- frame: where it goes, w and h: how big that is, rows: how many lines the list has
function BN.AffixView(frame, w, h, rows)
  local view = CreateFrame("Frame", nil, frame)
  local foot = -50 - (rows or ROWS) * HIGH

  view:SetAllPoints()
  view.sort = UI.Drop(view, 292, -7, 108, BN.Kinds, function() return sort end, function(value) sort = value end, 21)
  view.place = UI.Drop(view, 404, -7, 104, Places, function() return place end, function(value) place = value end, 21)
  view.known = UI.Drop(view, 512, -7, w - 520, KNOWN, function() return known end, function(value) known = value end, 21)

  for _, one in ipairs({ { "Affix", 10, 144 }, { "Kind", 158, 62 }, { "Your rank", 224, 62 }, { "Worn on", 288, 66 }, { "What it does", 358, 100 } }) do
    UI.Line(view, "GameFontNormalSmall", one[2], -35, one[3]):SetText(one[1])
  end

  -- looks through all of them, whatever the third dropdown says
  view.find = UI.Input(view, w - 172, -29, 164, 40, "Search all affixes", function(words) text = strtrim(words) end)

  view.list = UI.List(view, 1, -50, w - 2, rows or ROWS, HIGH, function(row)
    row.name = UI.Line(row, "GameFontHighlightSmall", 9, -4, 146)
    row.kind = UI.Line(row, "GameFontHighlightSmall", 157, -4, 64)
    row.rank = UI.Line(row, "GameFontHighlightSmall", 223, -4, 60)
    row.on = UI.Line(row, "GameFontHighlightSmall", 287, -4, 68)
    row.what = UI.Line(row, "GameFontHighlightSmall", 357, -4, w - 382)
    row.what:SetTextColor(0.75, 0.7, 0.77)
  end, function(row, item)
    row.name:SetText(BN.Kind(item.affix.sort, item.affix.name))
    row.kind:SetText(BN.Kind(item.affix.sort))
    row.rank:SetText(item.rank and (item.rank >= TOP and UI.GREEN or "") .. (BN.ROMAN[item.rank] or item.rank) .. (item.rank >= TOP and "|r" or "") or UI.GREY .. "-|r")
    row.on:SetText(item.on and item.on.slot or "")
    row.what:SetText(BN.AffixWords(item.affix, item.rank))
  end, function(item)
    if picked ~= item.affix.family then
      picked, target = item.affix.family, nil
    end
  end)
  view.note = UI.Label(view, "GameFontHighlightSmall", 12, foot - 6, 264)
  -- a few of them have a lot to say. All of it is in the tip of the line.
  view.note:SetHeight(h + foot - 10)
  view.note:SetJustifyV("TOP")
  view.where = UI.Button(view, "Where", 280, -h + 32, 58, function() BN.OpenPage("farm", picked and "affix:" .. picked or nil) end, "plain", 22)
  UI.Tip(view.where, "Where it drops", "Which raids and dungeons have it, how often on which Torment, and the way there.")
  view.buy = UI.Button(view, "Buy V", 218, -h + 32, 58, function() BN.BuyAffix(picked) end, "plain", 22)
  UI.Tip(view.buy, "Buy", "Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.")
  view.twice = UI.Button(view, "?", 344, -h + 32, 18, function() end, "quiet", 22)
  UI.Tip(view.twice, "Two-handed weapons", Gear.TWICE)
  view.target = UI.Drop(view, 366, -h + 33, 156, function() return Targets(BN.Affix(picked)) end, function() return target end, function(value) target = value end, 24)
  view.put = UI.Button(view, "Enhance", 528, -h + 34, w - 538, function()
    local one = target and Gear.For(picked, target)

    if one then
      Gear.AskPut(one)
    end
  end, "main", 26)
  UI.Tip(view.put, "Enhance", function()
    local one = target and Gear.For(picked, target)
    local ok, why = false, "Pick an affix first."

    if one then
      ok, why = Gear.CanPut(one)
    end

    return ok and format("%s goes on your %s. It asks first.", one.affix.name, one.worn.name) or why
  end)

  function view:Refresh()
    -- with a build it begins with what matters
    known = known or BN.Build() and #BN.Build().affixes > 0 and "build" or "all"

    local list, here = Items(), nil

    for _, item in ipairs(list) do
      here = item.affix.family == picked and item or here
    end

    here = here or list[1]
    picked = here and here.affix.family or nil
    self.sort:Refresh()
    self.place:Refresh()
    self.known:Refresh()
    self.list.selected = here
    self.list:Set(list, #BN.Affixes() == 0 and "Ebonhold hasn't told me its affixes yet." or known == "build" and not BN.Build() and "Follow a build first, in By the Tomes." or
      "No affix fits this.")

    local affix = here and here.affix
    local targets, there, best = Targets(affix), false, nil

    for _, one in ipairs(targets) do
      there = there or one[1] == target
      -- a place that's still free comes first
      best = best or not Gear.Worn(one[1]).affix and one[1] or nil
    end

    if not there then
      target = nil

      local plan, done = BN.Build() and BN.Build().class == BN.class and Gear.Plan(BN.Build()) or {}, nil

      -- the piece that your build has it on, and of several the first one where it's still missing
      for _, one in ipairs(targets) do
        if plan[one[1]] == picked then
          local worn = Gear.Worn(one[1])

          done = done or one[1]
          target = target or not (worn.affix == picked and worn.rank >= TOP) and one[1] or nil
        end
      end

      target = target or done

      -- where it is already it can only get better
      for _, one in ipairs(target and {} or targets) do
        target = Gear.Worn(one[1]).affix == picked and one[1] or target
      end

      target = target or best or targets[1] and targets[1][1]
    end

    local one = affix and target and Gear.For(picked, target)
    local buys = affix ~= nil and (here.rank or 0) < TOP and not (here.on and here.on.rank >= TOP)

    UI.Show(self.buy, buys)
    UI.Show(self.where, affix ~= nil)
    self.note:SetWidth(buys and 200 or 262)
    self.target:Refresh()
    UI.Show(self.target, targets[1] ~= nil)
    self.put:Usable(one ~= nil and Gear.CanPut(one) and not Gear.Putting())
    self.note:SetText(affix and format("%s: %s.%s", BN.Kind(affix.sort, affix.name), BN.AffixWords(affix, here.rank), one and one.worn.double and UI.GREEN .. " Twice that on your two-handed weapon.|r" or "") or "")
  end

  return view
end
