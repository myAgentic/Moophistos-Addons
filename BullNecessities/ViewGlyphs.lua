-- The tab Glyphs of a build: three major and three minor ones, what each does, and a button that puts it in when it's in your bags. A build only has those that its player has told. Without them the tab
-- says so, and below that it shows what others of the same class and role really have in, with how many of them have each one. See Glyphs.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Glyphs = BN.UI, BN.Glyphs
local min = math.min

local HIGH = 27
local UNDER, CLOSE = 32, 25             -- below the two lines that say whose they are the rows are closer together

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

  view.rows, view.top = rows, 0
  view.head = UI.Line(view, "GameFontHighlightSmall", 8, -6, wide - 108)
  view.head:SetTextColor(0.94, 0.55, 0.34)
  view.whose = UI.Line(view, "GameFontHighlightSmall", 8, -19, wide - 108)
  view.whose:SetTextColor(0.72, 0.67, 0.74)
  view.none = UI.Label(view, "GameFontHighlightSmall", 24, -46, wide - 48, "CENTER")
  view.none:SetTextColor(0.72, 0.67, 0.74)
  view.note = UI.Label(view, "GameFontHighlightSmall", 8, -12 - 6 * high, wide - 104)
  view.note:SetHeight(26)
  view.note:SetTextColor(0.72, 0.67, 0.74)
  view.mine = UI.Button(view, "Use mine", wide - 92, -14 - 6 * high, 76, function()
    local mine = Glyphs.Mine()

    if view.build and mine then
      view.build.glyphs = mine

      if type(view.build.from) == "table" then
        view.build.from.glyphs = nil
      end

      BN.Touch(view.build)
    end
  end, "plain", 20)
  UI.Tip(view.mine, "Use mine", "Puts the glyphs that you have in right now into this build.")

  -- own: it's one of your builds
  function view:Draw(build, own)
    local counts = build.class == BN.class
    local others = not build.glyphs and Glyphs.Others(build) or nil
    local list = build.glyphs or others and others.glyphs
    local mine, same, have = counts and Glyphs.Mine(), true, 0
    local top = others and UNDER or 0

    self.build = build

    for place, row in ipairs(rows) do
      local spell = list and list[place] or 0
      local state = counts and spell > 0 and Glyphs.State(spell)

      if top ~= self.top then
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, -4 - top - (place - 1) * (others and min(high, CLOSE) or high) - (place > 3 and (others and 2 or 5) or 0))
      end

      UI.Show(row, list and (spell > 0 or not others))
      row.spell, row.list = spell > 0 and spell or nil, list
      row.icon:SetTexture(spell > 0 and select(3, GetSpellInfo(spell)) or "Interface\\Icons\\INV_Misc_QuestionMark")
      row.icon:SetAlpha(spell > 0 and 1 or 0.4)
      row.name:SetText((place <= 3 and "Major: " or "Minor: ") .. (spell > 0 and (counts and state and UI.WHITE or UI.GOLD) .. Glyphs.Name(spell) .. "|r" or UI.GREY .. "any|r") .. (others and others.of > 1 and
        "  " .. UI.GREY .. BN.Speak("%d of %d", others.counts[place], others.of) .. "|r" or ""))
      row.what:SetText(spell > 0 and BN.SpellText(spell) or "")
      UI.Show(row.put, state == "bag")
      UI.Show(row.buy, counts and spell > 0 and not state)
      row.state:SetText(state == "in" and UI.GREEN .. "it's in|r" or "")
      have = have + (state == "in" and 1 or 0)
      same = same and mine and mine[place] == spell
    end

    if top ~= self.top then
      self.mine:ClearAllPoints()
      self.mine:SetPoint("TOPLEFT", wide - 92, others and -8 or -14 - 6 * high)
    end

    self.top, self.have = top, have

    -- not known: it says so first, and then whose the others are
    local lacks = own and "This build doesn't say any glyphs." or "The glyphs of this build aren't known."

    self.head:SetText(others and lacks or "")
    self.whose:SetText(others and (others.of > 1 and BN.Speak("What %d others of this class and role really have in, the most used first:", others.of) or "What another player of this class and role has in:") or "")
    self.none:SetText(list and "" or BN.Tongue(lacks) .. " " .. BN.Tongue("Nobody else who plays this has told any yet, either.") .. "\n\n" ..
      BN.Tongue("The game and Ebonhold's website don't show anybody's glyphs. They only come from players who tell theirs at level 80, and then they show up here by themselves."))

    local real = build.glyphs and build.from and build.from.glyphs and UI.GREEN .. BN.Tongue(build.from.glyphs) .. "|r"
    local yours = build.glyphs and counts and (have == 6 and UI.GREEN .. BN.Tongue("You have all six in.") .. "|r" or BN.Speak("You have %d of 6 in.", have))

    self.note:SetText((real or "") .. (real and yours and "  " or "") .. (yours or ""))
    UI.Show(self.mine, own and mine and not (build.glyphs and same))
  end

  return view
end
