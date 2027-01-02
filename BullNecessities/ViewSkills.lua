-- The tab Skills on the page By the Tomes: what to press against a boss and what against many. For a setup that somebody has shared it's what this player
-- really presses, with his skill bar, and for everything else a suggestion, see Skills.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Skills = BN.UI, BN.Skills
local format = string.format

local ROWS, HIGH = 8, 17

-- parent, how wide it is
function BN.SkillsView(parent, wide)
  local view, lists = CreateFrame("Frame", nil, parent), {}
  local half = wide / 2 - 14

  view:SetAllPoints()
  view.from = UI.Line(view, "GameFontHighlightSmall", 10, -7, wide - 20)
  Skin.Ink(view.from, "soft")

  for how, title in ipairs({ "Pushing: against a boss", "Farming: against many" }) do
    local x = 10 + (how - 1) * (half + 10)
    local list = { rows = {} }

    UI.Line(view, "GameFontNormalSmall", x, -26, half - 84):SetText(title)
    list.macro = UI.Button(view, "As a macro", x + half - 80, -23, 80, function()
      local steps = {}

      for _, one in ipairs(list.items or {}) do
        if #steps < 6 and one.name then
          local step = BN.Maker.Spell(GetSpellInfo(one.id or 0) or one.name, one.icon)

          step.how = #steps > 0 and "next" or nil
          steps[#steps + 1] = step
        end
      end

      BN.Maker.Open({ steps = steps, reset = { fight = true, after = 10 } })
    end, "quiet", 17)
    UI.Tip(list.macro, "As a macro", "Puts the first six into the Macro Maker, one after the other. There you change it the way you like it, before it goes on your bar.")

    for index = 1, ROWS do
      local row = CreateFrame("Frame", nil, view)

      row:SetPoint("TOPLEFT", x, -43 - (index - 1) * HIGH)
      row:SetWidth(half)
      row:SetHeight(HIGH)
      row:EnableMouse(true)
      row.icon = UI.Icon(row, 0, -1, 15)
      row.name = UI.Line(row, "GameFontHighlightSmall", 21, -3, half - 78)
      row.why = UI.Line(row, "GameFontHighlightSmall", half - 60, -3, 60, "RIGHT")
      row:SetScript("OnEnter", function(self)
        if self.spell then
          UI.SpellTip(self, self.spell)
        elseif self.tip then
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
          GameTooltip:SetText(BN.Tongue(self.tip), 1, 0.82, 0.4, 1, 1)
          GameTooltip:Show()
        end
      end)
      row:SetScript("OnLeave", function() GameTooltip:Hide() end)
      list.rows[index] = row
    end

    lists[how] = list
  end

  view.barWords = UI.Line(view, "GameFontHighlightSmall", 10, -185, 76)
  Skin.Ink(view.barWords, "soft")
  view.bar = {}

  for index = 1, 12 do
    local slot = CreateFrame("Frame", nil, view)

    slot:SetPoint("TOPLEFT", 88 + (index - 1) * 28, -182)
    slot:SetWidth(18)
    slot:SetHeight(18)
    slot:EnableMouse(true)
    slot.icon = UI.Icon(slot, 0, 0, 18)
    slot:SetScript("OnEnter", function(self)
      if self.spell then
        UI.SpellTip(self, self.spell)
      end
    end)
    slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
    view.bar[index] = slot
  end

  -- setup: what somebody has shared who plays this build, or nil
  function view:Draw(build, setup)
    local real = false
    local tree, sure = Skills.Tree(build)

    for how, list in ipairs(lists) do
      local casts = setup and Skills.Real(setup[how == 1 and "boss" or "mobs"])
      local items = casts or Skills.Suggest(build, how)

      real = real or casts ~= nil
      list.items = items
      UI.Show(list.macro, items[2] and build.class == BN.class and BN.Switch.May("maker"))

      for index, row in ipairs(list.rows) do
        local item = items[index]

        UI.Show(row, item)
        row.spell, row.tip = item and item.id, nil

        if item then
          row.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
          row.icon:SetAlpha(item.icon and 1 or 0.35)
          row.name:SetText(format("%s%d.|r %s", UI.GREY, index, (casts or item.known or build.class ~= BN.class) and item.name or UI.GREY .. item.name .. "|r"))
          row.why:SetText(casts and UI.WHITE .. item.part .. "%|r" or item.boosts > 0 and UI.GREEN .. "+ " .. BN.Plural(item.boosts, "Echo", "Echoes") .. "|r" or "")
          row.tip = not casts and format("%s.%s%s", item.name, item.boosts > 0 and format(" %s of this build %s it stronger, so it's further up.", BN.Plural(item.boosts, "Echo or glyph",
            "Echoes and glyphs"), item.boosts == 1 and "makes" or "make") or "", build.class == BN.class and not item.known and " You haven't learned it yet." or "") or nil
        end
      end
    end

    self.from:SetText(real and format("What %s presses, and how often. That's from real fights.", setup.by) or format("Suggested%s%s. What its Echoes make stronger is further up.", tree and tree ~= "" and " for " ..
      tree or "", sure and "" or " (no talents in it)"))

    local any = false

    for index, slot in ipairs(self.bar) do
      local spell = setup and setup.bar and (setup.bar[index] or 0) or 0
      local icon = spell > 0 and select(3, GetSpellInfo(spell))

      slot.spell, any = icon and spell or nil, any or icon ~= nil and icon ~= false
      UI.Show(slot, icon)

      if icon then
        slot.icon:SetTexture(icon)
      end
    end

    self.barWords:SetText(any and "Skill bar" or "")
  end

  return view
end
