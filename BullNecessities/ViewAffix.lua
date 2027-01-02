-- The library of affixes, in two lists: those that you know, and those that you don't. A line is a name with a dot in the color of its kind, who can use it, and what it does. Dropdowns and a search make it short, and below
-- it is what one can do with the picked one: put it on something that you wear, or buy it, find out where it drops, or ask other players for it. It's in the window Affix forge and in the Toolbelt's tool
-- Affixes, see PageAnvil.lua and PageBelt.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Gear = BN.UI, BN.Gear
local format, lower = string.format, string.lower

local ROWS, HIGH = 9, 20
local HEADS = { 19, 163, 267, 367, 447 } -- where the columns begin
local FITS = 4.3                         -- about so wide is a letter of what it does
local TOP = 5
local SAME = 104                         -- how wide the column "For" is
local COST = 72                          -- and the one with the price, without the gap behind it

local ONLY = {
  known = { { "all", "Everything" }, { "best", "Rank V" }, { "low", "Below rank V" }, { "worn", "On my gear" }, { "build", "In my build" } },
  unknown = { { "all", "Everything" }, { "build", "In my build" }, { "sale", "Seen for sale" }, { "every", "Drops anywhere" }, { "north", "In Wrath dungeons" }, { "raid", "In raids" } },
}

-- what's picked in each of the two lists: who = for whom, sort = the kind, only = see ONLY, text = the search, family = the affix, target = the slot that it goes to
local state = { known = { who = "mine", sort = 0, only = "all", text = "" }, unknown = { who = "mine", sort = 0, only = "all", text = "" } }

local function Fits(affix, slot)
  for _, one in ipairs(Gear.PLACES) do
    if one[1] == slot then
      return string.find(one[3], tostring(affix.sort), 1, true) ~= nil
    end
  end

  return false
end

-- where the picked one can go: places that take its kind and have something in them
local function Targets(affix)
  local list = {}

  for _, one in ipairs(affix and BN.AffixFits(affix, BN.class) and Gear.PLACES or {}) do
    local worn = Gear.Worn(one[1])

    if worn and Fits(affix, one[1]) then
      local has = worn.affix and BN.Affix(worn.affix)

      list[#list + 1] = { one[1], format("%s: %s%s", one[2], worn.double and "x2, " or "", has and format("has %s", BN.AffixRank(has.name, worn.rank)) or "free") }
    end
  end

  return list
end

-- for whom, for a dropdown
local function Whose()
  local list = { { "mine", "For my class" }, { "all", "All classes" }, { "every", "For everyone" } }

  for class, name in pairs(BN.CLASSES) do
    list[#list + 1] = { class, name }
  end

  table.sort(list, function(one, two)
    local a, b = string.find(one[1], "^%l") and 0 or 1, string.find(two[1], "^%l") and 0 or 1

    if a ~= b then
      return a < b
    elseif a == 1 then
      return one[2] < two[2]
    end

    return (one[1] == "mine" and 1 or one[1] == "all" and 2 or 3) < (two[1] == "mine" and 1 or two[1] == "all" and 2 or 3)
  end)

  return list
end

local function For(affix, who)
  if who == "mine" then
    return BN.AffixFits(affix, BN.class)
  elseif who == "every" then
    return affix.classes == 0
  end

  return who == "all" or affix.classes ~= 0 and BN.AffixFits(affix, who)
end

-- where it drops, in a few words
local function Where(affix)
  local kind, release = BN.Drops.Kind(affix)

  if kind == "raid" then
    return BN.Speak("raids, release %d", release)
  end

  return BN.Tongue(kind == "north" and "Wrath dungeons" or kind == "rare" and "any gear, rare" or kind == "every" and "any gear" or "nobody knows")
end

local function Items(lib)
  local now = state[lib]
  local list, worn = {}, BN.WornAffixes()
  local build, wanted = BN.Build(), {}
  local words = lower(now.text)

  for _, family in ipairs(build and build.affixes or {}) do
    wanted[family] = true
  end

  for _, affix in ipairs(BN.Affixes()) do
    local rank = BN.LearnedAffix(affix.family)

    if (rank ~= nil) == (lib == "known") then
      local on, price = worn[affix.family], lib == "unknown" and BN.AffixPrice(affix.family) or nil
      local kind = BN.Drops.Kind(affix)
      local only = now.only

      -- the search looks through all of them, whatever the dropdowns say
      if words ~= "" and string.find(lower(affix.name .. " " .. affix.what .. " " .. BN.Drops.Who(affix)), words, 1, true) or words == "" and For(affix, now.who) and (now.sort == 0 or affix.sort == now.sort) and (only == "all"
        or only == "best" and rank == TOP or only == "low" and rank < TOP or only == "worn" and on or only == "build" and wanted[affix.family] or only == "sale" and price or only == kind or only == "every" and kind == "rare") then
        local others = BN.KnownBy(affix.family)

        list[#list + 1] = { affix = affix, rank = rank, on = on, price = price, others = others, wanted = wanted[affix.family], tipTitle = affix.name, tip = format("%s, for %s. %s%s", BN.Kind(affix.sort),
          BN.Tongue(BN.Drops.Who(affix)), rank and format("You know rank %s: %s.", BN.ROMAN[rank] or rank, BN.AffixWords(affix, rank)) or "Learn it from old gear that has it.",
          (rank or 0) < TOP and format("\n\nRank V: %s.", affix.what) or "") .. (wanted[affix.family] and "\n\n" .. UI.GOLD .. BN.Tongue("Your build wants it.") .. "|r" or "") .. (others[1] and "\n\n" ..
          BN.Speak("%s knows it at rank V.", table.concat(others, ", ")) or "") .. "\n\n" .. BN.Tongue(BN.Drops.Line(affix) or "") .. (lib == "unknown" and BN.SellerLine(affix.family) or "") }
      end
    end
  end

  -- what your build wants comes first
  table.sort(list, function(one, two)
    if (one.wanted or false) ~= (two.wanted or false) then
      return one.wanted == true
    elseif one.affix.name ~= two.affix.name then
      return one.affix.name < two.affix.name
    end

    return one.affix.family < two.affix.family
  end)

  return list
end

-- how many there are in each of the two lists, for those that the dropdown at the left says
function BN.AffixCount(lib)
  local count = 0

  for _, affix in ipairs(BN.Affixes()) do
    count = count + (For(affix, state[lib].who) and (BN.LearnedAffix(affix.family) ~= nil) == (lib == "known") and 1 or 0)
  end

  return count
end

-- as much of it as fits on the line, up to a whole word. Before, each long one got smaller letters than the others, and was cut off all the same. All of it is below the list and in the tooltip.
function BN.AffixShort(words, wide)
  -- larger words need a bit more room
  local most = math.floor(wide / ((tonumber(BN.opt.textsize) or 100) > 100 and FITS + 0.4 or FITS))

  if #words <= most then
    return words
  end

  return (string.gsub(string.gsub(string.sub(words, 1, most - 2), "%s+%S*$", ""), "[,;:]$", "")) .. " ..."
end

-- frame: where it goes, w and h: how big that is, rows: how many lines the list has. view:Refresh("known") or view:Refresh("unknown") shows one of the two.
function BN.AffixView(frame, w, h, rows)
  local view = CreateFrame("Frame", nil, frame)
  local slim = w <= BN.WIDE              -- in the Toolbelt there are tabs at the left, so the dropdowns have a line of their own
  local top, drops, down = slim and -59 or -38, 10, slim and -33 or -8
  local head = slim and 14 or 15
  local foot = top - head - (rows or ROWS) * HIGH
  local lib = "known"

  local function Now()
    return state[lib]
  end

  -- as long as nobody knows a single price, what they do gets the room of that column
  local function Gone()
    return view.priced == false and COST or 0
  end

  view:SetAllPoints()
  view.who = UI.Drop(view, drops, down, 112, Whose, function() return Now().who end, function(value) Now().who = value end, 21)
  view.sort = UI.Drop(view, drops + 116, down, 92, BN.Kinds, function() return Now().sort end, function(value) Now().sort = value end, 21)
  view.only = UI.Drop(view, drops + 212, down, 116, function() return ONLY[lib] end, function() return Now().only end, function(value) Now().only = value end, 21)
  view.heads = {}

  for index, wide in ipairs({ 140, 100, 96, 70, w - 471 }) do
    view.heads[index] = MooSkin.Ink(UI.Line(view, "GameFontHighlightSmall", HEADS[index], top, wide), "soft")
  end

  view.find = UI.Input(view, w - 174, slim and -7 or -8, 164, 40, "Search all of them", function(words) Now().text = strtrim(words) end)
  view.list = UI.List(view, 1, top - head, w - 2, rows or ROWS, HIGH, function(row)
    row.kind = UI.Art(row, "Dot", 7, -7, 6, 6)
    row.name = UI.Line(row, "GameFontHighlightSmall", 18, -4, 124)
    -- what your build wants: a tick when you wear it, a ring when you don't
    row.want = UI.Art(row, "Ring", 145, -5, 10, 10)
    row.who = UI.Line(row, "GameFontHighlightSmall", 162, -4, 100)
    MooSkin.Ink(row.who, "soft")
    row.where = UI.Line(row, "GameFontHighlightSmall", 266, -4, 98)
    row.on = UI.Line(row, "GameFontHighlightSmall", 366, -4, 72)
    row.what = UI.Line(row, "GameFontHighlightSmall", 446, -4, w - 471)
    MooSkin.Ink(row.what, "soft")
  end, function(row, item)
    BN.KindDot(row.kind, item.affix.sort)
    UI.Show(row.want, item.wanted)

    if item.wanted then
      row.want:SetTexture(BN.ART .. (item.on and "Tick" or "Ring"))
      MooSkin.Fill(row.want, item.on and "good" or "soft")
    end

    row.name:SetText(item.affix.name)
    row.who:SetText(view.same and "" or BN.Tongue(BN.Drops.Who(item.affix)))

    -- without the column for whom the others have its room
    local left, more = view.same and SAME or 0, Gone()

    if row.left ~= left or row.more ~= more then
      row.left, row.more = left, more
      row.where:SetPoint("TOPLEFT", 266 - left, -4)
      row.on:SetPoint("TOPLEFT", 366 - left, -4)
      row.what:SetPoint("TOPLEFT", 446 - left - more, -4)
      row.what:SetWidth(w - 471 + left + more)
    end

    if lib == "known" then
      row.where:SetText(item.rank >= TOP and UI.GREEN .. BN.ROMAN[TOP] .. "|r" or BN.Speak("only %s", BN.ROMAN[item.rank] or item.rank))
      row.on:SetText(item.on and item.on.slot or "")
    else
      BN.Verbatim(row.where, item.others[1] and UI.GREEN .. BN.Speak("%s knows it", item.others[1]) .. "|r" or Where(item.affix))
      row.on:SetText(item.price and BN.Money(item.price) or view.priced and UI.GREY .. "-|r" or "")
    end

    row.what:SetText(BN.AffixShort(BN.AffixWords(item.affix, item.rank), w - 471 + left + more))
  end, function(item)
    if Now().family ~= item.affix.family then
      Now().family, Now().target = item.affix.family, nil
    end
  end)
  view.note = UI.Label(view, "GameFontHighlightSmall", 12, foot - 4, slim and 264 or w - 24)
  -- a few of them have a lot to say. All of it is in the tip of the line.
  view.note:SetHeight(slim and h + foot - 6 or h + foot - 38)
  view.note:SetJustifyV("TOP")
  view.where = UI.Button(view, "Where it drops", 0, 0, 84, function() BN.OpenPage("farm", Now().family and "affix:" .. Now().family or nil) end, "plain", 26)
  UI.Tip(view.where, "Where it drops", "Which raids and dungeons have it, how often on which Torment, and the way there.")
  view.buy = UI.Button(view, "", 0, 0, 96, function() BN.BuyAffix(Now().family) end, "main", 26)
  view.buy:Words(BN.Speak("Buy rank %s", BN.ROMAN[TOP]))
  UI.Tip(view.buy, "Buy", "Goes straight to the auction house and shows everything that has this affix at rank V, the cheapest first.")
  view.ask = UI.Button(view, "Ask for it", w - 100, -h + 34, 90, function() BN.AskAffixes(Now().family) end, "plain", 26)
  UI.Tip(view.ask, "Ask for it", "A question in the world chat or to your guild: who has this one? You say how much gold you pay, or you ask for a price. You see the line before it goes out.")
  view.twice = UI.Button(view, "?", 344, -h + 32, 18, function() end, "quiet", 22)
  UI.Tip(view.twice, "Two-handed weapons", Gear.TWICE)
  view.target = UI.Drop(view, 366, -h + 33, w - 496, function() return Targets(BN.Affix(Now().family)) end, function() return Now().target end, function(value) Now().target = value end, 24)
  view.put = UI.Button(view, "Enhance", w - 124, -h + 34, 114, function()
    local one = Now().target and Gear.For(Now().family, Now().target)

    if one then
      Gear.AskPut(one)
    end
  end, "main", 26)
  UI.Tip(view.put, "Enhance", function()
    local one = Now().target and Gear.For(Now().family, Now().target)
    local ok, why = false, "Pick an affix first."

    if one then
      ok, why = Gear.CanPut(one)
    end

    return ok and format("%s goes on your %s. It asks first.", one.affix.name, one.worn.name) or why
  end)

  -- which piece it goes on, when nobody has picked one
  local function Aim(affix, targets)
    local now, best, there = Now(), nil, false

    for _, one in ipairs(targets) do
      there = there or one[1] == now.target
      -- a place that's still free comes first
      best = best or not Gear.Worn(one[1]).affix and one[1] or nil
    end

    if there then
      return
    end

    now.target = nil

    local plan, done = BN.Build() and BN.Build().class == BN.class and Gear.Plan(BN.Build()) or {}, nil

    -- the piece that your build has it on, and of several the first one where it's still missing
    for _, one in ipairs(targets) do
      if plan[one[1]] == now.family then
        local worn = Gear.Worn(one[1])

        done = done or one[1]
        now.target = now.target or not (worn.affix == now.family and worn.rank >= TOP) and one[1] or nil
      end
    end

    now.target = now.target or done

    -- where it is already it can only get better
    for _, one in ipairs(now.target and {} or targets) do
      now.target = Gear.Worn(one[1]).affix == now.family and one[1] or now.target
    end

    now.target = now.target or best or targets[1] and targets[1][1]
  end

  function view:Refresh(which)
    if which and which ~= lib then
      lib = which
      self.find:Write(state[lib].text)
    end

    local now = Now()
    local list, here = Items(lib), nil

    for _, item in ipairs(list) do
      here = item.affix.family == now.family and item or here
    end

    here = here or list[1]
    now.family = here and here.affix.family or nil

    self.same, self.priced = list[1] ~= nil, lib == "known"

    for _, item in ipairs(list) do
      self.same = self.same and item.affix.classes == 0
      self.priced = self.priced or item.price ~= nil
    end

    for index, words in ipairs(lib == "known" and { "Affix", "For", "Your rank", "Worn on", "What it does" } or { "Affix", "For", "Where it drops", "Cost of rank V", "What it does" }) do
      self.heads[index]:SetText((index == 2 and self.same or index == 4 and not self.priced) and "" or words)
      self.heads[index]:SetPoint("TOPLEFT", HEADS[index] - (index > 2 and self.same and SAME or 0) - (index == 5 and Gone() or 0), top)
    end

    self.who:Refresh()
    self.sort:Refresh()
    self.only:Refresh()
    self.list.selected = here
    self.list:Set(list, #BN.Affixes() == 0 and "Ebonhold hasn't told me its affixes yet." or now.only == "build" and not BN.Build() and "Follow a build first, in By the Tomes." or
      now.text == "" and BN.AffixCount(lib) == 0 and (lib == "known" and "You haven't learned any of these yet. The other list says where they drop." or "You know all of them. Moo!") or "No affix fits this.")

    local affix = here and here.affix
    local known = lib == "known"
    local targets = known and Targets(affix) or {}

    if known and affix then
      Aim(affix, targets)
    end

    local one = known and affix and now.target and Gear.For(now.family, now.target)

    for _, button in ipairs({ self.buy, self.ask }) do
      UI.Show(button, affix and not known)
    end

    -- one that you only know at a lower rank can be bought, too
    UI.Show(self.buy, affix and (here.rank or 0) < TOP and not (here.on and here.on.rank >= TOP))
    UI.Show(self.where, affix ~= nil and (not known or here.rank < TOP and w > 700))
    self.buy:ClearAllPoints()
    self.where:ClearAllPoints()

    if known then
      self.buy:SetPoint("TOPLEFT", 242, -h + 34)
      self.where:SetPoint("TOPLEFT", 152, -h + 34)
    else
      self.buy:SetPoint("TOPLEFT", w - 288, -h + 34)
      self.where:SetPoint("TOPLEFT", w - 188, -h + 34)
    end

    UI.Show(self.twice, known and targets[1] ~= nil)
    UI.Show(self.target, targets[1] ~= nil)
    UI.Show(self.put, known and affix ~= nil)
    self.target:Refresh()
    -- one golden button: with a piece that it can go on right now that's "Enhance"
    local can = one ~= nil and one ~= false and Gear.CanPut(one) and not Gear.Putting()

    self.put:Usable(can)
    self.buy:Look(known and can and "plain" or "main")
    self.note:SetWidth(not slim and w - 24 or not known and w - 308 or here and here.rank < TOP and 224 or 326)

    -- only what the row had no room for
    local words = affix and BN.AffixWords(affix, here.rank) or ""
    local cut = BN.AffixShort(words, w - 471 + (self.same and SAME or 0) + Gone()) ~= words

    self.note:SetText(affix and (cut or one and one.worn.double) and format("%s: %s.%s", affix.name, words, one and one.worn.double and UI.GREEN .. " Twice that on your two-handed weapon.|r" or "") or "")
  end

  return view
end
