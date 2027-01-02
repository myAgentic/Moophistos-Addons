-- The tab Glyphs of a build: three major ones at the left and three minor ones at the right, each with the picture of the ability that it's about, what it does, whether you have it, and the button for the next
-- step. In a build of yours a click on one opens the list of all glyphs of the class, and a click there takes it. A build that doesn't say any shows what others of the same class and role really have in, and
-- says so. See Glyphs.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Glyphs = BN.UI, BN.Glyphs
local find, floor, lower = string.find, math.floor, string.lower

local KINDS = { "Major", "Minor" }
local TOP, HIGH = -24, 58               -- where the first ones begin, and how far apart they are
local ROWS, ROW = 6, 28                 -- of the list with all of them
local PUT = 62                          -- how wide a button next to a name is
local WIDE = 88                         -- and one at the bottom

-- frame: where it goes, wide: how much room there is. under: its last line goes below that frame, because it isn't high enough
function BN.GlyphsView(frame, wide, under)
  local view, cards = CreateFrame("Frame", nil, frame), {}
  local half = floor((wide - 24) / 2)
  local open, words = nil, ""           -- the place that the list is for, nil while the six are there, and what somebody looks for

  view:SetAllPoints()

  local six, all = CreateFrame("Frame", nil, view), CreateFrame("Frame", nil, view)

  six:SetAllPoints()
  all:SetAllPoints()
  view.six, view.all, view.cards, view.heads = six, all, cards, {}

  local function Open(place)
    open, words = place, ""
    all.find:Write("")
    all.find:ClearFocus()
    all.fresh = true
    GameTooltip:Hide()
    BN.Changed()
  end

  -- what's in the last line: x from the left edge of the view. It hangs at the lower edge where that's the one of the box, so it goes along when the window gets longer.
  local function Low(piece, x, y)
    piece:ClearAllPoints()

    if under then
      piece:SetPoint("TOPLEFT", view, "BOTTOMLEFT", x, y - 4)
    else
      piece:SetPoint("TOPLEFT", x, TOP - 3 * HIGH - 8 + y)
    end
  end

  -- The six

  for kind, name in ipairs(KINDS) do
    local x = 8 + (kind - 1) * (half + 8)

    UI.Line(six, "GameFontNormalSmall", x + 4, -8, 90):SetText(name)
    view.heads[kind] = UI.Line(six, "GameFontHighlightSmall", x + 94, -8, half - 98, "RIGHT")
    Skin.Ink(view.heads[kind], "soft")
  end

  for place = 1, 6 do
    local card = CreateFrame("Button", nil, six)

    card:SetPoint("TOPLEFT", place <= 3 and 8 or 16 + half, TOP - (place - 1) % 3 * HIGH)
    card:SetWidth(half)
    card:SetHeight(HIGH - 2)
    card.lit = UI.Row(card, "HIGHLIGHT", HIGH - 2, "veil")
    card.icon = UI.Icon(card, 4, -5, 30)
    card.plus = UI.Art(card, "Plus", 12, -13, 14, 14, "OVERLAY")
    Skin.Fill(card.plus, "soft")
    card.name = UI.Line(card, "GameFontHighlightSmall", 42, -4, half - 46)
    card.what = UI.Label(card, "GameFontHighlightSmall", 42, -18, half - 46)
    card.what:SetHeight(39)
    card.what:SetJustifyV("TOP")
    Skin.Ink(card.what, "soft")
    card.tick = UI.Art(card, "Tick", half - 15, -5, 11, 11, "OVERLAY")
    Skin.Fill(card.tick, "good")
    card.state = UI.Line(card, "GameFontHighlightSmall", half - 114, -4, 110, "RIGHT")
    Skin.Ink(card.state, "soft")
    card.put = UI.Button(card, "Put it in", half - PUT - 2, -2, PUT, function()
      BN.Say(InCombatLockdown() and "Not during a fight." or "There's no free place for this one yet. More of them open up as you level.")
    end, "plain", 17)
    UI.Cover(card.put, function() return card.list and Glyphs.Macro(place, card.list) end)
    UI.Tip(card.put, "Put it in", "Uses the glyph from your bags. When the game asks for the socket, click it.")
    card.buy = UI.Button(card, "Buy it", half - PUT - 2, -2, PUT, function()
      if card.spell then
        BN.BuyNamed(Glyphs.Item(card.spell))
      end
    end, "quiet", 17)
    UI.Tip(card.buy, "Buy it", "Looks for it at the auction house. Glyphs are made by scribes, so your own one can do it, too.")
    card:SetScript("OnClick", function()
      if view.own then
        Open(place)
      end
    end)
    card:SetScript("OnEnter", function(self)
      if self.spell then
        UI.SpellTip(self, self.spell, view.own and "Click to pick another one." or nil)
      end
    end)
    card:SetScript("OnLeave", function() GameTooltip:Hide() end)
    cards[place] = card
  end

  view.note = UI.Label(six, "GameFontHighlightSmall", 0, 0, wide - 24)
  view.note:SetHeight(26)
  Low(view.note, under and 4 or 12, 0)
  Skin.Ink(view.note, "soft")
  view.every = UI.Button(six, "All glyphs", 0, 0, WIDE, function() Open(1) end, "quiet", 20)
  UI.Tip(view.every, "All glyphs", "Every glyph of this class, what it does, and how many others use it.")
  view.mine = UI.Button(six, "Use mine", 0, 0, WIDE, function()
    local mine = Glyphs.Mine()

    if view.build and mine then
      Glyphs.Take(view.build, mine)
    end
  end, "plain", 20)
  UI.Tip(view.mine, "Use mine", "Puts the glyphs that you have in right now into this build.")
  view.take = UI.Button(six, "Take these", 0, 0, WIDE, function()
    if view.build and view.others then
      Glyphs.Take(view.build, view.others.glyphs)
    end
  end, "main", 20)
  UI.Tip(view.take, "Take these", "Puts these glyphs into your build. After that you can change each of them.")

  local last = wide - WIDE - (under and 0 or 8)

  Low(view.every, last, 0)
  Low(view.take, last - WIDE - 6, 0)

  -- All of them

  all.back = UI.Button(all, "Go back", 8, -4, 60, function() Open(nil) end, "quiet", 20)
  all.kinds = UI.Choice(all, 76, -4, { { 1, "Major", 60 }, { 2, "Minor", 60 } }, function() return open and open > 3 and 2 or 1 end, function(kind)
    local first, free = kind * 3 - 2, nil

    -- a place that's still open, or else the first one
    for place = first, first + 2 do
      free = free or ((view.build.glyphs or {})[place] or 0) == 0 and place or nil
    end

    open, all.fresh = free or first, true
    BN.Changed()
  end)
  all.find = UI.Input(all, wide - 168, -4, 160, 30, "Search", function(text)
    words = lower(strtrim(text))
    all.fresh = true
  end)
  all.list = UI.List(all, 1, -29, wide - 2, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 8, -4, 20)
    row.name = UI.Line(row, "GameFontHighlightSmall", 36, -2, wide - 166)
    row.what = UI.Line(row, "GameFontHighlightSmall", 36, -14, wide - 166)
    Skin.Ink(row.what, "soft")
    row.used = UI.Line(row, "GameFontHighlightSmall", wide - 124, -2, 104, "RIGHT")
    Skin.Ink(row.used, "soft")
    row.state = UI.Line(row, "GameFontHighlightSmall", wide - 124, -14, 104, "RIGHT")
    row:HookScript("OnEnter", function(self)
      local item = self.item

      if item and item.spell > 0 then
        UI.SpellTip(self, item.spell, item.level and BN.Speak("You can use it from level %d on.", item.level) or nil)
      end
    end)
    row:HookScript("OnLeave", function() GameTooltip:Hide() end)
  end, function(row, item)
    local real, state = item.spell > 0, item.state

    row.icon:SetTexture(item.icon)
    row.icon:SetAlpha(real and 1 or 0.4)
    row.name:SetText(real and Glyphs.Short(item.spell) or "Leave it open")
    row.what:SetText(real and BN.AffixShort(BN.SpellText(item.spell), wide - 166) or "Then this build says nothing about this place.")
    row.used:SetText((item.count or 0) > 0 and BN.Speak("used by %d of %d", item.count, item.of) or "")
    row.state:SetText(state == "in" and "it's in" or state == "bag" and "in your bags" or state == "bank" and "in your bank" or
      real and item.level and view.build.class == BN.class and item.level > UnitLevel("player") and BN.Speak("from level %d", item.level) or "")
    Skin.Ink(row.state, (state == "in" or state == "bag") and "good" or "soft")
  end, function(item)
    if view.own and open then
      Glyphs.Pick(view.build, open, item.spell)
      Open(nil)
    end
  end)

  -- what the list has: the ones that most others use first, then the ones that you have, and then by name
  local function Items(build)
    local kind, class = open > 3 and 2 or 1, build.class
    local others = Glyphs.Others(build)
    local used = others and others.every and others.every[kind] or {}
    local list, seen, counts, now = {}, {}, {}, build.glyphs and build.glyphs[open] or 0
    local picked

    for spell, count in pairs(used) do
      local name = Glyphs.Name(spell)

      counts[name] = (counts[name] or 0) + count
    end

    local function Add(spell, info)
      local name = Glyphs.Name(spell)

      if seen[name] then
        return
      end

      seen[name] = true

      if words == "" or find(lower(name), words, 1, true) or find(lower(BN.SpellText(spell)), words, 1, true) then
        local item = { spell = spell, icon = Glyphs.Icon(spell, class), level = info and info.level, name = name, count = counts[name] or 0, of = others and others.of,
          state = class == BN.class and Glyphs.State(spell) or nil }

        list[#list + 1] = item
        picked = Glyphs.Same(spell, now) and item or picked
      end
    end

    -- Ebonhold's own ones, that only players know of, go before the game's with the same name
    for spell in pairs(used) do
      Add(spell, Glyphs.Info(spell, class))
    end

    if now > 0 then
      Add(now, Glyphs.Info(now, class))
    end

    for _, info in ipairs((Glyphs.All(class))) do
      if info.kind == kind then
        Add(info.spell, info)
      end
    end

    table.sort(list, function(a, b)
      if a.count ~= b.count then
        return a.count > b.count
      elseif (a.state ~= nil) ~= (b.state ~= nil) then
        return a.state ~= nil
      end

      return a.name < b.name
    end)

    if view.own and now > 0 and words == "" then
      table.insert(list, 1, { spell = 0, icon = "Interface\\Icons\\INV_Misc_QuestionMark" })
    end

    return list, picked
  end

  local function DrawAll(build)
    local list, picked = Items(build)

    all.kinds:Refresh()
    all.list.selected = picked
    all.list:Set(list, "Nothing has these words.", all.fresh)
    all.fresh = nil
  end

  local function DrawSix(build, own)
    local counts = build.class == BN.class
    local others = not build.glyphs and Glyphs.Others(build) or nil
    local list = build.glyphs or others and others.glyphs
    local mine, have, wanted = counts and Glyphs.Mine(), { 0, 0 }, 0

    view.others = others

    for place, card in ipairs(cards) do
      local spell, kind = list and list[place] or 0, place > 3 and 2 or 1
      local state = counts and spell > 0 and Glyphs.State(spell)
      local told = others and spell > 0 and others.of > 1
      local put, buy = build.glyphs and state == "bag", build.glyphs and counts and spell > 0 and not state

      card.spell, card.list = spell > 0 and spell or nil, list
      UI.Show(card.icon, spell > 0)
      UI.Show(card.plus, spell == 0 and own)
      card.lit:SetAlpha((spell > 0 or own) and 1 or 0)
      UI.Show(card.put, put)
      UI.Show(card.buy, buy)
      UI.Show(card.tick, build.glyphs and state == "in")

      if spell > 0 then
        card.icon:SetTexture(Glyphs.Icon(spell, build.class))
      end

      card.state:SetText(told and BN.Speak("used by %d of %d", others.counts[place], others.of) or build.glyphs and state == "bank" and "in your bank" or "")

      card.name:SetWidth(half - 46 - ((put or buy) and PUT + 2 or told and math.max(84, (card.state:GetStringWidth() or 0) + 8) or build.glyphs and (state == "in" and 16 or state == "bank" and 74) or 0))
      card.name:SetPoint("TOPLEFT", 42, spell > 0 and -4 or -13)
      card.name:SetText(spell > 0 and Glyphs.Short(spell) or own and "Pick one" or "Left open")
      Skin.Ink(card.name, spell > 0 and "ink" or "soft")
      -- three lines of it, and the rest is in the tooltip
      card.what:SetText(spell > 0 and BN.AffixShort(BN.SpellText(spell), (half - 46) * 3 - 24) or "")

      have[kind] = have[kind] + (state == "in" and 1 or 0)
      wanted = wanted + (spell > 0 and 1 or 0)
    end

    for kind, head in ipairs(view.heads) do
      head:SetText(own and build.glyphs and counts and BN.Speak("%d of 3 in", have[kind]) or "")
    end

    view.have = have[1] + have[2]

    local note

    if others then
      note = own and counts and others.of > 1 and BN.Speak("This build has no glyphs yet. %d players of your class and role use these most.", others.of) or
        BN.Tongue(own and "This build has no glyphs yet." or "The glyphs of this build aren't known.") .. " " .. (others.of > 1 and BN.Speak("%d others of this class and role use these most.", others.of) or BN.Tongue("Another player of this class and role uses these."))
    elseif not list then
      note = own and counts and "Nobody with your class has shared glyphs yet." or "The glyphs of this build aren't known, and nobody else who plays this has told any."
    elseif counts then
      -- how many of them are in is in the two headings
      note = wanted == 0 and "Nothing picked yet. Click a place to see all glyphs for it." or view.have == wanted and "You have all of them in." or nil
      note = build.from and build.from.glyphs and BN.Tongue(build.from.glyphs) .. (note and " " .. BN.Tongue(note) or "") or note
    else
      note = build.from and build.from.glyphs
    end

    view.note:SetText(note or "")

    -- your own ones, when the build says something else
    local other, room = false, last

    for place = 1, mine and 6 or 0 do
      other = other or mine[place] > 0 and not Glyphs.Place(build.glyphs, mine[place])
    end

    room = room - (own and others and WIDE + 6 or 0)
    UI.Show(view.take, own and others)
    UI.Show(view.mine, own and other)
    room = room - (own and other and WIDE + 6 or 0)
    Low(view.mine, room, 0)
    view.note:SetWidth(room - 20)
  end

  -- own: it's one of your builds, gold: is "Take these" the next step of the page?
  function view:Draw(build, own, gold)
    -- the list belongs to one build
    if build ~= self.build then
      open = nil
    end

    self.build, self.own = build, own
    self.take:Look(gold and "main" or "plain")
    UI.Show(six, not open)
    UI.Show(all, open)

    if open then
      DrawAll(build)
    else
      DrawSix(build, own)
    end
  end

  return view
end
