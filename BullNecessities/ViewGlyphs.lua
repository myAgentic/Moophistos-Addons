-- The tab Glyphs of a build: three major and three minor ones, what each does, and a button that puts it in when it's in your bags. Every build has something here: its own ones, what most players of
-- the role have, or the usual ones of the game, and a line says which of those it is. See Glyphs.lua.

local _, BN = ...

local UI, Glyphs = BN.UI, BN.Glyphs

local HIGH = 27

-- frame: where it goes, wide: how much room there is. more: more lines for the words, in a higher window
function BN.GlyphsView(frame, wide, high)
  local view, rows = CreateFrame("Frame", nil, frame), {}

  high = high or HIGH
  view:SetAllPoints()

  for place = 1, 6 do
    local row = CreateFrame("Frame", nil, view)

    row:SetPoint("TOPLEFT", 8, -4 - (place - 1) * high - (place > 3 and 5 or 0))
    row:SetWidth(wide - 16)
    row:SetHeight(high)
    row:EnableMouse(true)
    row.icon = UI.Icon(row, 0, -3, 20)
    row.name = UI.Line(row, "GameFontHighlightSmall", 27, -2, wide - 160)
    row.what = UI.Line(row, "GameFontHighlightSmall", 27, -14, wide - 136)
    row.what:SetTextColor(0.68, 0.62, 0.7)
    row.state = UI.Line(row, "GameFontHighlightSmall", wide - 116, -8, 100, "RIGHT")
    row.put = UI.Button(row, "Put it in", wide - 92, -3, 76, function() BN.Say("Not during a fight.") end, "main", 19)
    UI.Cover(row.put, function() return row.list and Glyphs.Macro(place, row.list) end)
    UI.Tip(row.put, "Put it in", "Uses the glyph from your bags. When the game asks for the socket, click it.")
    row.buy = UI.Button(row, "Buy it", wide - 92, -3, 76, function()
      if row.spell then
        BN.BuyNamed(Glyphs.Name(row.spell))
      end
    end, "quiet", 19)
    UI.Tip(row.buy, "Buy it", "Looks for it at the auction house. Glyphs are made by scribes, so your own one can do it, too.")
    row:SetScript("OnEnter", function(self)
      if self.spell then
        UI.SpellTip(self, self.spell)
      end
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[place] = row
  end

  view.rows = rows
  view.note = UI.Label(view, "GameFontHighlightSmall", 8, -12 - 6 * high, wide - 104)
  view.note:SetHeight(26)
  view.note:SetTextColor(0.72, 0.67, 0.74)
  view.mine = UI.Button(view, "Use mine", wide - 92, -14 - 6 * high, 76, function()
    local mine = Glyphs.Mine()

    if view.build and mine then
      view.build.glyphs = mine

      if view.build.from then
        view.build.from.glyphs = nil
      end

      BN.Touch(view.build)
    end
  end, "plain", 20)
  UI.Tip(view.mine, "Use mine", "Puts the glyphs that you have in right now into this build.")

  -- own: it's one of your builds
  function view:Draw(build, own)
    local counts = build.class == BN.class
    local list, note = Glyphs.Of(build)
    local mine, same, have = counts and Glyphs.Mine(), true, 0

    self.build = build

    for place, row in ipairs(rows) do
      local spell = list and list[place] or 0
      local state = counts and spell > 0 and Glyphs.State(spell)

      UI.Show(row, list)
      row.spell, row.list = spell > 0 and spell or nil, list
      row.icon:SetTexture(spell > 0 and select(3, GetSpellInfo(spell)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.icon:SetAlpha(spell > 0 and 1 or 0.4)
      row.name:SetText((place <= 3 and "Major: " or "Minor: ") .. (spell > 0 and (counts and state and UI.WHITE or UI.GOLD) .. Glyphs.Name(spell) .. "|r" or UI.GREY .. "any|r"))
      row.what:SetText(spell > 0 and BN.SpellText(spell) or "")
      UI.Show(row.put, state == "bag")
      UI.Show(row.buy, counts and spell > 0 and not state)
      row.state:SetText(state == "in" and UI.GREEN .. "it's in|r" or "")
      have = have + (state == "in" and 1 or 0)
      same = same and mine and mine[place] == spell
    end

    self.have = have
    self.note:SetText(note and UI.EMBER .. note .. "|r" or list and counts and (have == 6 and UI.GREEN .. "You have all six in.|r" or BN.Speak("You have %d of 6 in.", have)) or "")
    UI.Show(self.mine, own and mine and not same)
  end

  return view
end
