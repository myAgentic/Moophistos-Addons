-- What somebody plays, to look at and nothing more: Echoes, affixes, gear, stats, talents and glyphs, each on a tab. The page Friends and guild shows it for whoever you pick.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Gear = BN.UI, BN.Gear
local format, floor = string.format, math.floor

local ROW = 20
local PERCENT = { crit = true, haste = true, hit = true, arp = true, dodge = true, parry = true, block = true }
local TABS = { { "echoes", "Echoes" }, { "affixes", "Affixes" }, { "gear", "Gear" }, { "stats", "Stats" }, { "talents", "Talents" }, { "glyphs", "Glyphs" } }

local Items = {}

function Items.echoes(build, own)
  local list, mine = {}, own and BN.Echoes.Mine() or {}

  for place, wish in ipairs(build.echoes) do
    local echo = BN.Echoes.Echo(wish.g, build.class)

    if echo then
      list[#list + 1] = { icon = echo.icon, name = BN.Echoes.Color(echo.name, echo.best), what = BN.SpellText(echo.ids[echo.best]) or table.concat(echo.families, ", "), has = mine[wish.g] and true, last = mine[wish.g] and
        BN.Tongue("you have it") or own and BN.Tongue("missing") or (wish.n or 0) > 1 and "x" .. wish.n or "", spell = echo.ids[echo.best], echoid = echo.ids[echo.best], quality = echo.best, place = place }
    end
  end

  return list, "Nobody knows this player's Echoes."
end

function Items.affixes(build)
  local list, at = {}, {}

  for slot, family in pairs(build.spots or {}) do
    at[family] = slot
  end

  for _, family in ipairs(build.affixes) do
    local affix = BN.Affix(family)

    if affix then
      list[#list + 1] = { name = BN.Kind(affix.sort, affix.name), what = affix.what, last = at[family] and Gear.PlaceName(at[family]) or "", tipTitle = affix.name, tip = affix.what, family = family }
    end
  end

  return list, "Nobody has seen this player's affixes."
end

function Items.gear(build)
  local list = {}

  for _, place in ipairs(Gear.PLACES) do
    local one = build.gear and build.gear[place[1]]

    if one then
      local name, link, quality, level, _, _, _, _, _, icon = GetItemInfo(one[1])
      local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 1]
      local enchant = (one[2] or 0) > 0 and Gear.EnchantWords(one[2], one[1])

      list[#list + 1] = { icon = icon or "Interface\\Icons\\INV_Misc_QuestionMark", name = (color and color.hex or "|cffffffff") .. (name or Gear.Name(one[1]) or "Item " .. one[1]) .. "|r", what = enchant or BN.Tongue(place[2]), last =
        level and BN.Speak("level %d", level) or "", link = link, hover = function(tip) UI.ItemTip(tip, link or one[1]) end }
    end
  end

  return list, "Nobody has seen this player's gear."
end

-- Those that the player's own addon has told, or else what the items add up to
function Items.stats(build, _, setup)
  local list, told = {}, setup and setup.stats
  local sum, count = {}, 0

  if not told or not next(told) then
    told, sum, count = nil, Gear.Sum(build.gear)
  end

  local wants = {}

  for place, key in ipairs(build.stats or {}) do
    wants[key] = place
  end

  for _, stat in ipairs(BN.STATS) do
    local number = told and told[stat.key] or not told and sum[stat.key]

    if number and number > 0 then
      list[#list + 1] = { name = stat.name, what = wants[stat.key] and UI.GOLD .. BN.Speak("number %d for this build", wants[stat.key]) .. "|r" or "", last = told and PERCENT[stat.key] and format("%.1f%%", number) or
        BN.Number(floor(number + 0.5)) }
    end
  end

  if not told and count > 0 then
    table.insert(list, 1, { name = UI.GREY .. BN.Tongue("From the items alone") .. "|r", what = BN.Speak("without gems, enchants and talents, %s", BN.Tongue(BN.Plural(count, "piece"))), last = "" })
  end

  return list, "Nobody has seen this player's gear."
end

-- What an Echo or an affix does is often longer than the line. It ends between two words then, instead of getting tiny letters, and the tooltip has all of it.
local LETTER = 4.5                      -- how wide one of them is, more or less

local function Brief(text, room)
  local most = floor(room / LETTER * 100 / (tonumber(BN.opt.textsize) or 100))

  if #text <= most or string.find(text, "|", 1, true) then
    return text
  end

  return (string.gsub(string.match(string.sub(text, 1, most - 2), "^(.*)%s") or text, "[%s%.,;:]+$", "")) .. "..."
end

-- frame: where it goes, wide and high: how much room there is
function BN.PeekView(frame, wide, high)
  local view, tab = CreateFrame("Frame", nil, frame), "echoes"
  local width = floor((wide - 15) / #TABS)
  local options = {}

  for index, one in ipairs(TABS) do
    options[index] = { one[1], one[2], width }
  end

  view:SetAllPoints()
  view.tabs = UI.Choice(view, 0, 0, options, function() return tab end, function(value)
    tab = value
    BN.Changed()
  end, 21, true)

  local box = UI.Box(view, 0, -24, wide, high - 24)

  view.box = box
  view.list = UI.List(box, 1, -1, wide - 2, floor((high - 26) / ROW), ROW, function(row)
    row.icon = UI.Icon(row, 6, -2, 16)
    row.name = UI.Line(row, "GameFontHighlightSmall", 28, -4, wide * 0.36)
    row.what = UI.Line(row, "GameFontHighlightSmall", 36 + wide * 0.36, -4, wide * 0.64 - 138)
    MooSkin.Ink(row.what, "soft")
    row.last = UI.Line(row, "GameFontHighlightSmall", wide - 98, -4, 78, "RIGHT")
    row.tick = MooSkin.Fill(UI.Art(row, "Tick", wide - 30, -5, 10, 10, "OVERLAY"), "good")
  end, function(row, item)
    -- names of affixes are short, and what they do is long
    local room = item.family and 118 or wide * 0.36
    local from = item.family and 134 or 36 + wide * 0.36

    UI.Show(row.icon, item.icon)
    row.icon:SetTexture(item.icon)
    row.name:ClearAllPoints()
    row.name:SetPoint("TOPLEFT", item.icon and 28 or 8, -4)
    row.name:SetWidth(room)
    row.name:SetText(item.name)
    row.what:ClearAllPoints()
    row.what:SetPoint("TOPLEFT", from, -4)

    -- the tick needs some room in front of the scroll bar
    local aside = item.has and 14 or 0
    local free = wide - 102 - aside - from

    row.what:SetWidth(free)
    row.what:SetText(Brief(item.what or "", free))
    row.last:SetPoint("TOPLEFT", wide - 98 - aside, -4)
    row.last:SetText(item.last or "")
    UI.Show(row.tick, item.has)
  end, function(item)
    if item.family then
      BN.OpenPage("farm", "affix:" .. item.family)
    end
  end)

  view.trees = UI.Trees(box, 1, -8, wide - 2, function() end)
  view.glyphs = BN.GlyphsView(box, wide)
  view.blank = MooSkin.Ink(UI.Label(box, "GameFontHighlightSmall", 40, -14, wide - 80, "CENTER"), "soft")
  view.points = UI.Label(box, "GameFontHighlightSmall", 10, 42 - high, wide - 20)
  MooSkin.Ink(view.points, "soft")

  -- own: is it your class?  setup: what the player's own addon has told, or nil
  function view:Draw(build, setup)
    local own = build and build.class == BN.class
    local lists = build and Items[tab] ~= nil
    local blank = not build and "Echoes, gear, talents and glyphs show up here as soon as they're known." or nil

    self.tabs:Refresh()
    UI.Show(self.list, lists)

    if lists then
      local list, empty = Items[tab](build, own, setup)

      self.list:Set(list, empty)
    end

    local open = build and tab == "talents" and build.talents and BN.Talents.TreesOf(build.class)[1] ~= nil

    UI.Show(self.trees, open)
    UI.Show(self.points, open)

    if open then
      self.trees:Set(BN.Talents.Ranks(build.talents, build.class), nil, false, build.class)
      self.points:SetText((BN.Talents.Short(build.talents)) or "")
    elseif build and tab == "talents" then
      blank = "Nobody knows this player's talents."
    end

    UI.Show(self.glyphs, build and tab == "glyphs")

    if build and tab == "glyphs" then
      self.glyphs:Draw(build, false)
    end

    self.blank:SetText(blank or "")
  end

  function view:Tab(name)
    tab = name
    BN.Changed()
  end

  return view
end
