-- My Echoes: what you have in this life, how far your build is, all that there is for your class, and your loadouts. Tiles with names or only pictures, filters, a search and an order.
-- Pick one, and the card at the right says what it does in each quality, where its tome comes from, and what one can do with it: keep it for the next life, swap it for one orb or for
-- several, bring it to a better quality, or put it on your build. It opens in the place of Ebonhold's own window for Echoes, see Instead.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local Skin = MooSkin
local UI, Echoes, Know = BN.UI, BN.Echoes, BN.Know
local format, find, lower = string.format, string.find, string.lower
local max, min = math.max, math.min

local WIDE, HIGH = 900, 620
local INNER = WIDE - 28
local TOP, HALL = 56, 426               -- where the tiles begin, and how much room there is for them
local SIDE = 304                        -- the card at the right
local LEFT = INNER - SIDE - 8
local PLACES = 6                        -- for the next life
local MANY = { 1, 2, 5, 10, 25, 50, 100 }       -- orbs for one choice

local page = { name = "echoes", label = "My Echoes", moo = 3, big = { WIDE, HIGH } }
local part = {}
local view, words, role, quality = "mine", "", "", -1
local states, orders = { mine = "", build = "", all = "" }, { mine = "best", build = "build", all = "name" }
local chosen, grade                     -- the group of the one that you're looking at, and one of its qualities
local orbs = 1                          -- so many for one choice
local marks                             -- while you pick several for orbs: { the number of a spell, ... }, otherwise nil

local VIEWS = {
  { "mine", "This life", 80, "The Echoes that you have right now." },
  { "build", "My build", 80, "Every Echo of the build that you follow, and which ones are still missing." },
  { "all", "All Echoes", 84, "Every Echo of your class, also those that need a tome." },
  { "loads", "Loadouts", 80, "Ebonhold keeps several sets of Echoes for you. Here you play another one, or open one more." },
}

-- what the third dropdown lets through on each of them: { key, words, does an item fit }
local STATES = {
  mine = {
    { "", "Everything" },
    { "in", "In my build", function(item) return item.wish end },
    { "out", "Not in my build", function(item) return not item.wish end },
    { "kept", "Kept for my next life", function(item) return item.kept end },
  },
  build = {
    { "", "Everything" },
    { "missing", "Still missing", function(item) return not item.done end },
    { "done", "Complete", function(item) return item.done end },
    { "tome", "Needs a tome", function(item) return not item.open end },
  },
  all = {
    { "", "Everything" },
    { "have", "I have it", function(item) return item.count > 0 end },
    { "not", "I don't have it", function(item) return item.count == 0 end },
    { "in", "In my build", function(item) return item.wish end },
    { "tome", "Needs a tome", function(item) return not item.open and not item.off end },
    { "known", "Tome learned", function(item) return item.echo.tome and (item.open or item.off) end },
    { "off", "Tome switched off", function(item) return item.off end },
  },
}

local ORDERS = {
  { "best", "Best quality first" },
  { "name", "By name" },
  { "count", "Most stacks first" },
  { "build", "In my build's order" },
}

-- the number of an Echo's spell that you have, or its best one. And how many you have, and in which quality.
local function Best(echo, mine)
  local one = mine[echo.group]

  if one then
    for id in pairs(one.ids) do
      if Echoes.Quality(id) == one.best then
        return id, one.count, one.best
      end
    end
  end

  return echo.ids[echo.best], 0, echo.best
end

-- all that the page says about an Echo
local function Item(echo, mine, locked, wish, place, class)
  local id, count, best = Best(echo, mine)
  local open, sure = Echoes.Unlocked(echo)
  local item = { echo = echo, id = id, spell = id, echoid = id, count = count, yours = count, quality = best, wish = wish, place = place, kept = locked[echo.group] ~= nil, open = open }

  if echo.tome then
    item.off = BN.Call(BN.Part("PerkService", "IsTomeEchoDisabled"), Echoes.TomeOf(echo)) and true or false
    item.known = open and sure or item.off
  end

  if wish then
    item.have, item.asked = Echoes.Have(mine, wish), Echoes.Asked(wish, class)
    item.done = item.have >= ((wish.n or 0) > 0 and item.asked or 1)
  end

  return item
end

local function Passes(item)
  local echo = item.echo

  if words ~= "" and not find(Echoes.Words(echo), words, 1, true) or role ~= "" and not Echoes.InFamily(echo, role) then
    return false
  elseif quality >= 0 and not (view == "all" and echo.ids[quality] or view ~= "all" and item.quality == quality) then
    return false
  end

  for _, state in ipairs(STATES[view]) do
    if state[1] == states[view] and state[3] and not state[3](item) then
      return false
    end
  end

  return true
end

local COMPARE = {
  best = function(a, b) return a.quality, b.quality end,
  count = function(a, b) return a.count, b.count end,
  build = function(a, b) return -(a.place or 9999), -(b.place or 9999) end,
}

-- what shows on this page, in its order. Without the filters it's everything, that's for the numbers below.
local function Items(build, mine, locked)
  local list, wishes = {}, {}
  local class = build and build.class or BN.class

  for place, wish in ipairs(build and build.echoes or {}) do
    wishes[wish.g] = { wish, place }
  end

  local function Add(echo)
    local wish = wishes[echo.group] or {}
    local item = Item(echo, mine, locked, wish[1], wish[2], class)

    if Passes(item) then
      list[#list + 1] = item
    end
  end

  if view == "build" then
    for _, wish in ipairs(build and build.echoes or {}) do
      local echo = Echoes.Echo(wish.g, class)

      if echo then
        Add(echo)
      end
    end
  else
    for _, echo in ipairs(Echoes.All().list) do
      if view == "all" or mine[echo.group] then
        Add(echo)
      end
    end
  end

  local Compare = COMPARE[orders[view]]

  table.sort(list, function(a, b)
    local one, two = 0, 0

    if Compare then
      one, two = Compare(a, b)
    end

    if one ~= two then
      return one > two
    elseif a.echo.name ~= b.echo.name then
      return a.echo.name < b.echo.name
    end

    return a.echo.group < b.echo.group
  end)

  return list
end

-- The tiles

local function Marked(id)
  for place, one in ipairs(marks or {}) do
    if one == id then
      return place
    end
  end
end

-- the picture with a rim in the color of its quality, and small signs in its corners
local function Picture(tile, x, y, size)
  local top = CreateFrame("Frame", nil, tile)

  tile.rim = UI.Fill(tile, 1, 1, 1, 1, "BORDER")
  tile.rim:ClearAllPoints()
  tile.rim:SetPoint("TOPLEFT", x, y)
  tile.rim:SetWidth(size)
  tile.rim:SetHeight(size)
  tile.icon = UI.Icon(tile, x + 2, y - 2, size - 4)
  top:SetAllPoints()
  tile.lock = UI.Art(top, "Lock", x - 3, y + 3, 13, 13, "ARTWORK")
  Skin.Fill(tile.lock, "goldink")
  -- complete: a tick on a round piece of its own
  tile.done = UI.Art(top, "Dot", x + size - 9, y - size + 10, 13, 13, "ARTWORK")
  Skin.Fill(tile.done, "good")
  tile.tick = UI.Art(top, "Tick", x + size - 6, y - size + 7, 7, 7, "OVERLAY")
  Skin.Fill(tile.tick, "card")
  tile.mark = UI.Art(top, "Dot", x + size / 2 - 9, y - size / 2 + 9, 18, 18, "ARTWORK")
  Skin.Fill(tile.mark, "gold")
  tile.number = UI.Line(top, "GameFontHighlightSmall", x + size / 2 - 12, y - size / 2 + 6, 24, "CENTER")
  Skin.Ink(tile.number, "ongold")
end

local function PaintPicture(tile, item)
  local red, green, blue = Echoes.Tint(item.quality)
  local pale = item.count == 0
  local mark = Marked(item.id)

  tile.rim:SetTexture(red, green, blue, pale and 0.35 or 0.9)
  tile.icon:SetTexture(item.echo.icon)
  tile.icon:SetVertexColor(pale and 0.55 or 1, pale and 0.5 or 1, pale and 0.55 or 1)
  tile.icon:SetAlpha(pale and not item.open and 0.45 or 1)
  UI.Show(tile.lock, item.kept)
  UI.Show(tile.done, item.done)
  UI.Show(tile.tick, item.done)
  UI.Show(tile.mark, mark)
  tile.number:SetText(mark or "")
end

local function BuildTile(tile)
  Picture(tile, 4, -4, 28)
  tile.name = UI.Line(tile, "GameFontHighlightSmall", 37, -5, tile:GetWidth() - 37 - 4)
  tile.what = UI.Line(tile, "GameFontHighlightSmall", 37, -19, tile:GetWidth() - 37 - 4 - 30)
  tile.count = UI.Line(tile, "GameFontHighlightSmall", tile:GetWidth() - 38, -19, 34, "RIGHT")
end

-- what a tile says below the name
local function State(item)
  if view == "build" then
    if item.done then
      return UI.GREEN .. BN.Tongue("you have it") .. "|r"
    elseif item.off then
      return UI.EMBER .. BN.Tongue("tome switched off") .. "|r"
    elseif not item.open then
      return UI.GREY .. BN.Tongue("needs a tome") .. "|r"
    end

    -- how many are there is right next to it, "0/2"
    return ""
  elseif item.wish then
    return UI.GREEN .. BN.Speak("your build, %d", item.place) .. "|r"
  elseif item.off then
    return UI.EMBER .. BN.Tongue("tome switched off") .. "|r"
  elseif item.count == 0 and not item.open then
    return UI.GREY .. BN.Tongue("needs a tome") .. "|r"
  elseif item.count > 0 and BN.Build() then
    return UI.GREY .. BN.Tongue("not in your build") .. "|r"
  end

  return ""
end

-- How many you have, and how many there can be. That's a number for each quality by itself, so with several of them there can be more in all.
local function Number(item)
  local count = view == "build" and item.have or item.count
  local most = view == "build" and (item.wish.n or 0) > 0 and item.asked or item.echo.stacks

  return count, most > 1 and count <= most and "/" .. most or ""
end

local function PaintTile(tile, item)
  local count, most = Number(item)

  PaintPicture(tile, item)
  BN.Verbatim(tile.name, Echoes.Color(item.echo.name, item.quality))
  tile.name:SetAlpha(item.count == 0 and view ~= "build" and 0.6 or 1)
  tile.what:SetText(State(item))

  -- also for one that you don't have yet: how often you could
  tile.count:SetText((count > 0 or view == "build") and count .. most or most ~= "" and UI.GREY .. "0" .. most .. "|r" or "")
end

local function BuildSmall(tile)
  local wide = tile:GetWidth()

  Picture(tile, (wide - 38) / 2, -3, 38)
  tile.count = UI.Line(tile, "GameFontHighlightSmall", 0, -42, wide, "CENTER")
end

local function PaintSmall(tile, item)
  local count, most = Number(item)

  PaintPicture(tile, item)
  tile.count:SetText(count > 0 and count .. most or "")
end

-- a click on a tile: look at it, or pick it for an orb
local function Click(item)
  if not marks then
    if chosen ~= item.echo.group then
      grade = nil
    end

    chosen = item.echo.group
    return
  end

  local place = Marked(item.id)

  if place then
    table.remove(marks, place)
  elseif item.kept and item.count <= 1 then
    BN.Say("That one is kept for your next life. Unlock it first.")
  elseif #marks >= BN.Swap.Left() then
    BN.Say(Echoes.Orbs() > BN.Swap.Left() and BN.Speak("%d orbs may go, the others stay, and every one that you pick takes one.", BN.Swap.Left()) or format("You have %s, and every one that you pick takes one.", BN.Plural(Echoes.Orbs(), "orb")))
  else
    marks[#marks + 1] = item.id
  end
end

-- What one can do

-- One stack goes away, and a new choice of three comes. More orbs make a better quality more likely.
local function Forget()
  local item, count = part.item, min(orbs, max(1, BN.Swap.Left()))
  local spare = false

  for _, one in ipairs(BN.Build() and BN.Swap.Others(BN.Build()) or {}) do
    spare = spare or one.id == item.id
  end

  BN.Guard.Ask({ "Forget one stack?", "Forget one stack?" }, function() return (count > 1 and BN.Speak("%d Orbs of Lost Memories take one stack of %s away and bring one new choice of three. Each orb after the first one adds 1%% to the chance for the best quality.",
    count, item.echo.name) or BN.Speak("One Orb of Lost Memories takes one stack of %s away and brings a new choice of three.", item.echo.name)) .. (item.wish and not spare and "\n\n" .. UI.EMBER ..
    BN.Tongue("Your build wants this one.") .. "|r" or "") end, function() return { { id = item.id, hand = true } } end, count > 1 and format("Swap it for %d orbs", count) or "Swap it for an orb", function()
    if spare and count == 1 then
      BN.Swap.Start(item.id)
    else
      BN.Guard.Watch()

      local ok, why = Echoes.Forget(item.id, count)

      if not ok then
        BN.Say(why or "That didn't work.")
      end
    end
  end, "Keep it", item.wish ~= nil and not spare, nil, false, false, true)
end

-- The two ways to a better quality, side by side: see ViewGrades.lua. With the quality that you're looking at, when you have that one.
local function Raise()
  local echo, id = part.item.echo, grade and part.item.echo.ids[grade]
  local mine = Echoes.Mine()[echo.group]

  BN.ShowGrades(echo.group, id and mine and mine.ids[id] and id ~= echo.ids[echo.best] and id or nil)
end

local function Several()
  local names, wanted = {}, 0

  for index, id in ipairs(marks) do
    names[index] = GetSpellInfo(id) or "?"

    for _, wish in ipairs(BN.Build() and BN.Build().echoes or {}) do
      wanted = wanted + (wish.g == Echoes.Group(id) and 1 or 0)
    end
  end

  local function List()
    local list = {}

    for index, id in ipairs(marks or {}) do
      list[index] = { id = id, hand = true }
    end

    return list
  end

  BN.Guard.Ask({ "forgetmany", format("Forget %d Echoes?", #marks) }, function() return BN.Speak("One stack of each of them goes away for one orb each, and as many new choices of three come one after the other: %s.", table.concat(names, ", ")) ..
    (wanted > 0 and "\n\n" .. UI.EMBER .. BN.Speak("Your build wants %d of them.", wanted) .. "|r" or "") end, List, format("Swap them for %s", BN.Plural(#marks, "orb")), function()
    BN.Guard.Watch()

    local ok, why = Echoes.ForgetMany(marks or {})

    if ok then
      marks = nil
    else
      BN.Say(why or "That didn't work.")
    end
  end, "Keep them", wanted > 0, nil, false, false, true)
end

-- marks what the build doesn't want, the poorest first, as far as the orbs go
local function MarkOthers()
  marks = {}

  for _, one in ipairs(BN.Build() and BN.Swap.Others(BN.Build()) or {}) do
    if #marks < BN.Swap.Left() and not one.kept then
      marks[#marks + 1] = one.id
    end
  end

  if not marks[1] then
    BN.Say(BN.Build() and "Everything that you have is in your build." or "Follow a build first.")
  end
end

-- at level 1 a tome that's learned can be switched on and off
local function Turns(item)
  return item.echo.tome and item.known and UnitLevel("player") == 1
end

local function Tome()
  BN.Call(BN.Part("PerkService", "ToggleTomeEcho"), Echoes.TomeOf(part.item.echo))
  BN.After(0.6, BN.Changed)
end

local function Want()
  local build, group = BN.Build(), part.item.echo.group
  local place = build and BN.HasEcho(build, group)

  if place then
    table.remove(build.echoes, place)
    BN.Touch(build)
  elseif build then
    BN.WantEcho(build, group)
  else
    BN.Say("Follow a build first.")
    BN.OpenPage("tomes")
  end
end

-- where its tome comes from, and what the auction house asks for it: "from dungeon bosses, 240g at the auction house"
local function Source(echo)
  local way, words_, price = Know.Way(echo), "", nil

  for _, one in ipairs(Know.WAYS) do
    words_ = one[1] == way and one[2] or words_
  end

  for _, id in pairs(echo.ids) do
    local worth = BN.Worth("item:" .. id + 100000)

    price = worth and worth > 0 and min(price or worth, worth) or price
  end

  return BN.Tongue(words_) .. (price and ", " .. BN.Speak("%s at the auction house", BN.Money(price)) or "")
end

-- Building

local function BuildCard(frame, at)
  local card = UI.Box(frame, at, -TOP, SIDE, 306, 0.85, 0.55)
  local wide = SIDE - 24
  local half = (wide - 6) / 2

  part.card = card
  part.rim = UI.Fill(card, 1, 1, 1, 1, "BORDER")
  part.rim:ClearAllPoints()
  part.rim:SetPoint("TOPLEFT", 12, -12)
  part.rim:SetWidth(42)
  part.rim:SetHeight(42)
  part.icon = UI.Icon(card, 14, -14, 38)
  part.name = UI.Line(card, "GameFontNormalLarge", 62, -12, wide - 50)
  part.how = UI.Line(card, "GameFontHighlightSmall", 62, -32, wide - 50)
  part.families = UI.Line(card, "GameFontHighlightSmall", 62, -46, wide - 50)
  Skin.Ink(part.families, "soft")
  part.grades = {}

  for index = 0, 4 do
    part.grades[index] = UI.Button(card, "", 12, -62, 60, function() grade = index end, "quiet", 18)
    UI.Tip(part.grades[index], function() return BN.Speak("%s in this quality", part.item and part.item.echo.name or "") end, "Every quality is an Echo of its own, with its own stacks. A click shows what this one does.")
  end

  part.text = UI.Label(card, "GameFontHighlightSmall", 12, -86, wide)
  part.text:SetHeight(74)
  part.text:SetJustifyV("TOP")
  part.state = UI.Label(card, "GameFontHighlightSmall", 12, -164, wide)
  part.state:SetHeight(26)
  part.lasso = UI.Button(card, "", 12, -193, wide, function()
    local group = part.item.echo.group

    if BN.Lasso.At(group) then
      BN.Lasso.Off(group)
    else
      BN.ShowLasso(group)
    end
  end, "main", 24)
  part.loop = UI.Flat(part.lasso, 59, 8, -3, 18, "OVERLAY")
  UI.Tip(part.lasso, "Echo Lasso", "Puts this one on the rope: it's caught as soon as it comes up, or orbs hunt for exactly that one. It doesn't have to be in your build.")

  part.lock = UI.Button(card, "", 12, -220, half, function() BN.Locks.Set(part.item.echo.group, not part.item.kept) end, "plain", 24)
  UI.Tip(part.lock, "For your next life", "Ebonhold has up to six places that keep an Echo when a life ends.")
  part.want = UI.Button(card, "", 18 + half, -220, half, Want, "quiet", 24)

  part.swap = UI.Button(card, "Swap it", 12, -247, half - 66, Forget, "plain", 24)
  UI.Tip(part.swap, "Swap it for an orb", "One Orb of Lost Memories takes one stack away and brings a new choice of three. It asks before.")
  part.orbs = UI.Drop(card, 12 + half - 62, -247, 62, function()
    local list = {}

    for _, count in ipairs(MANY) do
      if count == 1 or count <= BN.Swap.Left() then
        list[#list + 1] = { count, BN.Plural(count, "orb"), count > 1 and "It's still one stack and one new choice. Each orb after the first one adds 1% to the chance for the best quality." or nil }
      end
    end

    return list
  end, function() return min(orbs, max(1, BN.Swap.Left())) end, function(count) orbs = count end, 24)
  part.raise = UI.Button(card, "", 18 + half, -247, half, Raise, "plain", 24)
  UI.Tip(part.raise, "Upgrade it", function()
    return part.item and part.item.count > 0 and (part.rises and "Orbs of Lost Memories make it better: a draw costs little and can go wrong, an upgrade costs more and is certain. Click: shows both. It asks before an orb is spent."
      or part.item.kept and "It's locked for your next life, and the server doesn't change those." or "There's no better quality of it.") or "You don't have it."
  end)
  part.tome = UI.Button(card, "Where its tome drops", 12, -274, half, function() BN.OpenPage("farm", part.item.echo.name) end, "quiet", 24)
  part.turn = UI.Button(card, "", 18 + half, -274, half, Tome, "quiet", 24)
  UI.Tip(part.turn, "Its tome", function() return part.item and Turns(part.item) and "An Echo whose tome is switched off doesn't come any more." or "At level 1 a tome that you've learned can be switched off, and then its Echo doesn't come any more." end)
end

local function BuildShelf(frame, at)
  local shelf = UI.Box(frame, at, -TOP - 312, SIDE, HALL - 312, 0.85, 0.4)

  part.shelf = shelf
  UI.Line(shelf, "GameFontNormal", 12, -7, SIDE - 24):SetText("For your next life")
  part.places = {}

  for index = 1, PLACES do
    local seat = CreateFrame("Button", nil, shelf)

    seat:SetPoint("TOPLEFT", 12 + (index - 1) * 47, -25)
    seat:SetWidth(40)
    seat:SetHeight(40)
    Skin.Fill(UI.Soft(seat, nil, 6), "sunk")
    seat.icon = UI.Icon(seat, 3, -3, 34)
    seat.lock = UI.Art(seat, "Lock", 11, -11, 18, 18, "OVERLAY")
    Skin.Fill(seat.lock, "faint")
    seat:SetScript("OnClick", function(self)
      if self.group then
        chosen, grade = self.group, nil
        BN.Changed()
      end
    end)
    UI.Tip(seat, function() return seat.title end, function() return seat.tip end)
    part.places[index] = seat
  end

  part.auto = UI.Tick(shelf, "Lock the important ones for me", 12, -73, SIDE - 24, function(on)
    BN.opt.locks = on
    BN.Changed()
  end)
  part.kept = UI.Line(shelf, "GameFontHighlightSmall", 12, -95, SIDE - 24)
end

function page.build(frame)
  part.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value)
    view, chosen, grade, marks = value, nil, nil, nil

    if value == "loads" then
      BN.Loads.Ask()
    end

    BN.Changed()
  end, 22, true)
  part.tools = UI.Line(frame, "GameFontHighlightSmall", 350, -6, INNER - 350, "RIGHT")

  -- what shows, and in which order
  part.filters = CreateFrame("Frame", nil, frame)
  part.filters:SetPoint("TOPLEFT", 0, -28)
  part.filters:SetWidth(INNER)
  part.filters:SetHeight(22)
  part.search = UI.Input(part.filters, 0, 0, 190, 40, "Search: a name, or what it does", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)

  local grades, roles = { { -1, "Every quality" } }, { { "", "For every role" } }

  for index = 0, 3 do
    grades[index + 2] = { index, Echoes.Color(BN.QUALITY[index], index) }
  end

  for index, one in ipairs(BN.ROLES) do
    roles[index + 1] = { one[1], one[2] }
  end

  part.quality = UI.Drop(part.filters, 196, 0, 104, grades, function() return quality end, function(value) quality = value end, 22)
  part.role = UI.Drop(part.filters, 304, 0, 110, roles, function() return role end, function(value) role = value end, 22)
  part.which = UI.Drop(part.filters, 418, 0, 146, function() return STATES[view] or STATES.all end, function() return states[view] or "" end, function(value) states[view] = value end, 22)
  part.order = UI.Drop(part.filters, 568, 0, 146, ORDERS, function() return orders[view] or "name" end, function(value) orders[view] = value end, 22)
  part.looks = UI.Choice(part.filters, INNER - 146, 0, { { "names", "Names", 66, "Tiles with their names." }, { "pictures", "Pictures", 74, "Only the pictures, so that more of them fit." } }, function() return BN.opt.echolook end,
    function(value) BN.opt.echolook = value BN.Changed() end, 22)

  local box = UI.Box(frame, 0, -TOP, LEFT, HALL, 0.9, 0.5)

  part.hall = box
  part.empty = UI.Empty(box, INNER, HALL, page.moo)
  part.list = UI.Grid(box, 1, -2, LEFT - 2, 3, 11, 38, BuildTile, PaintTile, Click)
  part.small = UI.Grid(box, 1, -2, LEFT - 2, 11, 7, 58, BuildSmall, PaintSmall, Click)
  BuildCard(frame, LEFT + 8)
  BuildShelf(frame, LEFT + 8)
  part.loads = UI.Loads(frame, 0, -28, INNER, HALL + 60)

  -- below: how far it is, and picking several at once
  local low = -TOP - HALL - 8

  part.sum = UI.Label(frame, "GameFontHighlightSmall", 2, low - 2, 360)
  part.sum:SetHeight(25)
  part.far = UI.Bar(frame, 0, low - 22, LEFT, 4)
  Skin.Fill(part.far.full, "faint")
  part.several = UI.Button(frame, "Swap several for orbs", LEFT - 170, low, 170, function() marks = {} end, "quiet", 26)
  UI.Tip(part.several, "Swap several for orbs", "Click as many Echoes as you like, and they all go for one orb each. It asks before.")
  part.others = UI.Button(frame, "Mark what my build doesn't want", INNER - 520, low, 220, MarkOthers, "quiet", 26)
  part.go = UI.Button(frame, "", INNER - 294, low, 220, Several, "main", 26)
  part.stop = UI.Button(frame, "Cancel", INNER - 68, low, 68, function() marks = nil end, "quiet", 26)

  -- how many orbs are never spent, for everything on this page that takes some
  part.stay, part.stayWords = BN.Guard.Stay(frame, INNER - 250, low - 7, 200)

  local last = low - 38

  part.spare = UI.Button(frame, "Swap what isn't in my build", 0, last, 200, function() BN.OpenPage("tomes", "swap") end, "quiet", 24)
  UI.Tip(part.spare, "Swap what isn't in my build", "By the Tomes does it one after the other and takes what your build wants. It asks before.")
  part.rope = UI.Button(frame, "Echo Lasso", 206, last, 110, function() BN.ShowLasso() end, "quiet", 24)
  UI.Tip(part.rope, "Echo Lasso", "What's on the rope is caught as soon as it comes up, and orbs can hunt for it.")
  -- the ways to other windows
  part.away = UI.Drop(frame, INNER - 132, last, 132, { { "tomes", "By the Tomes" }, { "web", "Moo's Web" }, { "theirs", "Ebonhold's window", "Its own window for Echoes." } }, function() end, function(where)
    if where == "theirs" then
      BN.Switch.Theirs("echoes")
    else
      BN.OpenPage(where)
    end
  end, 24)
  part.away:Words("Go to")
end

-- opens it with something typed into the search already
function BN.SeekEcho(name)
  BN.OpenPage("echoes", "all")

  if part.search then
    part.search:Write(name)
    words = lower(name)
    BN.Changed()
  end
end

-- more: which of the lists
function page.show(more)
  for _, one in ipairs(VIEWS) do
    if more == one[1] then
      view, marks = more, nil
    end
  end

  Echoes.Learn()
  BN.Loads.Ask()
end

-- Filling

local function FillCard(item, places)
  local echo = item.echo
  local mine = Echoes.Mine()[echo.group]
  local shown = grade and echo.ids[grade] and grade or item.quality
  local red, green, blue = Echoes.Tint(shown)
  local at, count = 12, 0

  part.rim:SetTexture(red, green, blue, 0.9)
  part.icon:SetTexture(echo.icon)
  BN.Verbatim(part.name, Echoes.Color(echo.name, shown))

  local here = mine and mine.byQuality[shown] or 0

  part.how:SetText(item.count == 0 and "You don't have it" or here == item.count and BN.Speak("You have %d of %d", item.count, echo.stacks) or
    BN.Speak("%d of %d in this quality, %d in all", here, echo.stacks, item.count))
  part.families:SetText(table.concat(echo.families, ", "))

  for index = 0, 4 do
    count = count + (echo.ids[index] and 1 or 0)
  end

  local wide = min(92, (SIDE - 24 - (count - 1) * 4) / max(1, count))

  for index = 0, 4 do
    local button, stacks = part.grades[index], mine and mine.byQuality[index] or 0

    UI.Show(button, echo.ids[index])

    if echo.ids[index] then
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", at, -62)
      button:Wide(wide, 18)
      button:Look(index == shown and "on" or "quiet")
      button:Words(Echoes.Color(BN.Tongue(BN.QUALITY[index]), index) .. (stacks > 0 and " " .. stacks or ""))
      at = at + wide + 4
    end
  end

  part.text:SetText(BN.SpellText(echo.ids[shown]) or "")

  local about = item.wish and UI.GREEN .. BN.Speak("Number %d on your build's list.", item.place) .. "|r" or BN.Build() and UI.GREY .. BN.Tongue("Your build doesn't want it.") .. "|r" or
    UI.GREY .. BN.Tongue("You don't follow a build yet.") .. "|r"
  local tome = ""

  if echo.tome then
    tome = item.off and UI.EMBER .. BN.Tongue("Its tome is switched off, so it can't come.") .. "|r" or item.known and BN.Tongue("You know its tome.") or
      UI.EMBER .. BN.Tongue("It needs a tome that this character hasn't learned.") .. "|r"

    if not item.known and not item.off then
      tome = UI.EMBER .. BN.Tongue("Needs a tome") .. "|r: " .. Source(echo)
    end
  end

  part.state:SetText(about .. (tome ~= "" and "\n" .. tome or ""))
  part.lock:Words(item.kept and "Unlock it" or "Lock it")
  part.lock:Look(item.kept and "on" or "plain")
  part.lock:Usable(not BN.Locks.Busy())
  part.want:Words(item.wish and "Take it off my build" or "Add it to my build")
  part.lasso:Words(BN.Lasso.At(echo.group) and "Take it off the rope" or "Lasso it")

  -- gold as long as there's something to catch, and while you pick several the gold is down there
  local look = (BN.Lasso.At(echo.group) or marks or item.count >= echo.stacks) and "plain" or "main"

  part.lasso:Look(look)
  Skin.Fill(part.loop, look == "main" and "ongold" or "soft")

  local held = item.count > 0 and not item.kept

  -- can one of the stacks that you have get better?
  part.rises = false

  for id in pairs(mine and mine.ids or {}) do
    part.rises = part.rises or Echoes.Quality(id) < echo.best and Echoes.Free(mine, id) > 0
  end

  part.swap:Usable(held and BN.Swap.Left() > 0 and not BN.Swap.On())
  part.orbs:Usable(held and BN.Swap.Left() > 1)
  part.orbs:Refresh()
  part.raise:Words("Upgrade it")
  part.turn:Words(item.off and "Switch its tome on" or "Switch its tome off")

  -- what can't be done with this one isn't there, and the others move up
  local seat = 0
  -- without the shelf the card is higher, and the texts get some of that
  local more = places > 0 and 0 or 30

  part.text:SetHeight(74 + more)
  part.state:SetPoint("TOPLEFT", 12, -164 - more)
  part.state:SetHeight(26 + more)
  part.lasso:SetPoint("TOPLEFT", 12, -193 - 2 * more)

  for _, one in ipairs({ { part.lock, (item.kept or item.count > 0) and places > 0 }, { part.want, true }, { part.swap, true, part.orbs }, { part.raise, part.rises }, { part.tome, echo.tome }, { part.turn, Turns(item) } }) do
    UI.Show(one[1], one[2])

    if one[2] then
      local x, y = seat % 2 == 0 and 12 or 18 + (SIDE - 30) / 2, -220 - 2 * more - 27 * math.floor(seat / 2)

      one[1]:SetPoint("TOPLEFT", x, y)

      if one[3] then
        one[3]:SetPoint("TOPLEFT", x + (SIDE - 30) / 2 - 62, y)
      end

      seat = seat + 1
    end
  end
end

local function FillShelf(locked, count, places)
  local at = 0

  for group, id in pairs(locked) do
    at = at + 1

    local seat, echo = part.places[at], Echoes.Echo(group)

    if seat then
      seat.group, seat.spell = group, id
      seat.icon:SetTexture(echo and echo.icon or select(3, GetSpellInfo(id)))
      seat.icon:Show()
      seat.lock:Hide()
      seat.title, seat.tip = echo and echo.name or GetSpellInfo(id) or "?", "It comes along into your next life. Click to look at it."
    end
  end

  for index = at + 1, PLACES do
    local seat, open = part.places[index], index <= places

    seat.group = nil
    seat.icon:Hide()
    UI.Show(seat.lock, not open)
    seat.title, seat.tip = open and "A free place" or "Not open yet", open and "Pick an Echo that you have, and click \"Lock it\"." or "The next milestone of Soul Ashes opens it."
  end

  part.auto:Set(BN.opt.locks)
  part.kept:SetText(BN.Speak("%d of %d places are taken.", count, places))
end

-- the line below the tiles, and how full the bar next to it is
local function Sum(build, all)
  if view == "build" and build then
    local far, tally = Echoes.Progress(build), Echoes.Tally(build)

    return BN.Speak("%s: %d of %d stacks, %s.", build.name, far.have, far.want, BN.Tongue(#far.missing == 0 and "it's complete" or format("%s still missing", BN.Plural(#far.missing, "Echo", "Echoes")))) .. (tally.over > 0 and " " .. BN.Speak("The most is %d: %s.", tally.most, Echoes.TallyWords(tally)) or ""),
      far.want > 0 and far.have / far.want or 0
  end

  return BN.Tongue(format("%s in this life.", BN.Plural(all or 0, "Echo", "Echoes"))) .. " " .. (build and BN.Speak("You follow %s.", build.name) or BN.Tongue("You don't follow a build yet."))
end

function page.refresh()
  local build, loads = BN.Build(), view == "loads"
  local rerolls, banishes, freezes = Echoes.Tools()

  part.views:Refresh()
  part.tools:SetText(BN.Guard.Words() .. ", " .. BN.Tongue(BN.Plural(rerolls, "reroll")) .. ", " .. BN.Tongue(BN.Plural(banishes, "banish", "banishes")) .. ", " .. BN.Tongue(BN.Plural(freezes, "freeze")))
  UI.Show(part.loads, loads)

  for _, one in ipairs({ part.filters, part.hall, part.shelf, part.sum, part.spare, part.rope }) do
    UI.Show(one, not loads)
  end

  part.empty:Set(nil)

  if loads then
    for _, one in ipairs({ part.card, part.far, part.several, part.others, part.go, part.stop, part.stay, part.stayWords }) do
      one:Hide()
    end

    part.loads:Refresh()
    BN.HeadLine("")

    return
  end

  local mine, all = Echoes.Mine()
  local count, places, locked = BN.Locks.State()

  -- what's picked for an orb may be gone by now
  for index = #(marks or {}), 1, -1 do
    local group = Echoes.Group(marks[index])

    if not mine[group] or not mine[group].ids[marks[index]] then
      table.remove(marks, index)
    end
  end

  local list = Items(build, mine, locked)
  local grid = BN.opt.echolook == "pictures" and part.small or part.list
  local item

  part.quality:Refresh()
  part.role:Refresh()
  part.which:Refresh()
  part.order:Refresh()
  part.looks:Refresh()

  for _, one in ipairs(list) do
    if one.echo.group == chosen then
      item = one
    end
  end

  -- it may be on another list now, for example after it was swapped
  if not item and chosen and Echoes.Echo(chosen) then
    local wish, place

    for index, one in ipairs(build and build.echoes or {}) do
      if one.g == chosen then
        wish, place = one, index
      end
    end

    item = Item(Echoes.Echo(chosen), mine, locked, wish, place, build and build.class)
  end

  item = item or list[1]
  UI.Show(part.list, grid == part.list)
  UI.Show(part.small, grid == part.small)
  grid.selected = not marks and item or nil
  grid:Set(list, (words ~= "" or role ~= "" or quality >= 0 or states[view] ~= "") and "Nothing fits. Take the search or a filter away." or view == "build" and (build and "This build has no Echoes yet." or
    "Follow a build first, on the page By the Tomes. Then this shows how far it is.") or view == "mine" and "Nothing here yet. Every Echo that you take shows up." or "", part.shown ~= view)
  part.shown, part.item = view, item
  UI.Show(part.card, item)

  if item then
    FillCard(item, places)
  end

  -- the places for the next life only once the server has said how many there are
  UI.Show(part.shelf, places > 0)
  part.card:SetHeight(places > 0 and 306 or HALL)
  FillShelf(locked, count, places)

  -- nothing in this life yet: one sentence, and nothing around it that can't be used
  local bare = view == "mine" and not next(mine)

  part.hall:SetWidth(bare and INNER or LEFT)
  part.rope:SetPoint("TOPLEFT", bare and 0 or 206, -TOP - HALL - 46)

  if bare then
    part.empty:Set("Nothing here yet. Every Echo that you take shows up.", "See all Echoes", function() BN.OpenPage("echoes", "all") end)

    for _, one in ipairs({ part.filters, part.list, part.small, part.card, part.shelf, part.sum, part.spare }) do
      one:Hide()
    end
  end

  local text, far = Sum(build, all)

  part.sum:SetText(marks and (#marks > 0 and BN.Speak("%s picked.", BN.Tongue(BN.Plural(#marks, "Echo", "Echoes"))) or BN.Tongue("Click the Echoes that shall go. A second click takes one off again.")) or text)
  UI.Show(part.far, far and not marks)
  part.far:Set(far or 0)
  Skin.Fill(part.far.full, (far or 0) >= 1 and "good" or "faint")
  UI.Show(part.several, view == "mine" and not marks and list[1] and BN.Swap.Left() > 0)
  UI.Show(part.others, marks and build)

  for _, one in ipairs({ part.go, part.stop }) do
    UI.Show(one, marks)
  end

  for _, one in ipairs({ part.stay, part.stayWords }) do
    UI.Show(one, not marks and not bare)
  end

  part.go:Words(marks and #marks > 0 and BN.Speak("Swap them for %s", BN.Tongue(BN.Plural(#marks, "orb"))) or "Swap them")
  part.go:Usable(marks and #marks > 0)
  BN.HeadLine("")
end

page.parts = function()
  local shelf = part.shelf and not part.shelf:IsShown() and part.card or part.shelf

  return setmetatable({ shelf = shelf, seats = part.places, acts = { part.lock, part.want, part.swap, part.raise, part.tome }, list = part.small and part.small:IsShown() and part.small or part.list }, { __index = part })
end

-- which tab shows, for a link to it (LinkTo.lua)
function page.at()
  return view
end

BN.Page(page)
