-- My Echoes: everything that you have, what your build still wants, and all that there is, in one list. Pick one, and the buttons next to it lock it for your next life, swap it for an orb, put it into
-- your build or say where its tome comes from. It opens in the place of Ebonhold's own window for Echoes, see Instead.lua.

local _, BN = ...

local UI, Echoes = BN.UI, BN.Echoes
local format, find, lower = string.format, string.find, string.lower

local WIDE, HIGH = 780, 528
local INNER, LEFT = WIDE - 28, 440
local ROWS, LINE = 17, 22
local PLACES = 6

local page = { name = "echoes", label = "My Echoes", moo = 3, big = { WIDE, HIGH } }
local part = {}
local view, words, role = "mine", "", ""
local chosen                            -- the group of the one that you're looking at

local VIEWS = { { "mine", "What I have", 104 }, { "build", "Still missing", 104, "What the build that you follow still wants." }, { "all", "All there are", 104, "Every Echo of your class, also those whose tome you don't have." } }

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

local function Fits(echo)
  return (words == "" or find(Echoes.Words(echo), words, 1, true)) and (role == "" or Echoes.InFamily(echo, role))
end

local function Items(build, mine, locked)
  local list = {}

  local function Add(echo, wish, place)
    local id, count, quality = Best(echo, mine)

    if Fits(echo) then
      list[#list + 1] = { echo = echo, id = id, spell = id, echoid = id, count = count, quality = quality, wish = wish, place = place, kept = locked[echo.group] ~= nil, open = Echoes.Unlocked(echo) }
    end
  end

  if view == "build" then
    for place, wish in ipairs(build and build.echoes or {}) do
      local echo = Echoes.Echo(wish.g, build.class)

      if echo and Echoes.Have(mine, wish) < ((wish.n or 0) > 0 and Echoes.Asked(wish, build.class) or 1) then
        Add(echo, wish, place)
      end
    end

    return list
  end

  local wishes = {}

  for place, wish in ipairs(build and build.echoes or {}) do
    wishes[wish.g] = { wish, place }
  end

  for _, echo in ipairs(Echoes.All().list) do
    if view == "all" or mine[echo.group] then
      Add(echo, unpack(wishes[echo.group] or {}))
    end
  end

  table.sort(list, function(a, b)
    if a.quality ~= b.quality then
      return a.quality > b.quality
    end

    return a.echo.name < b.echo.name
  end)

  return list
end

local function Row(row)
  row.icon = UI.Icon(row, 6, -3, 16)
  row.name = UI.Line(row, "GameFontHighlightSmall", 28, -5, 196)
  row.lock = UI.Art(row, "Lock", 226, -5, 12, 12, "OVERLAY")
  row.lock:SetVertexColor(1, 0.8, 0.32)
  row.count = UI.Line(row, "GameFontHighlightSmall", 242, -5, 44, "RIGHT")
  row.what = UI.Line(row, "GameFontHighlightSmall", 296, -5, 128, "RIGHT")
end

local function Paint(row, item)
  row.icon:SetTexture(item.echo.icon)
  row.name:SetText(Echoes.Color(item.echo.name, item.quality))
  row.name:SetAlpha(item.count == 0 and not item.open and 0.5 or 1)
  UI.Show(row.lock, item.kept)
  row.count:SetText(item.count > 0 and item.count .. (item.echo.stacks > 1 and "/" .. item.echo.stacks or "") or "")
  row.what:SetText(item.wish and UI.GREEN .. BN.Speak("your build, %d", item.place) .. "|r" or item.count == 0 and not item.open and UI.GREY .. BN.Tongue("needs a tome") .. "|r" or item.count > 0 and BN.Build() and UI.EMBER ..
    BN.Tongue("not in your build") .. "|r" or "")
end

-- One orb takes one stack of it away, and brings a new choice of three.
local function Forget()
  local item = part.item
  local spare = false

  for _, one in ipairs(BN.Build() and BN.Swap.Others(BN.Build()) or {}) do
    spare = spare or one.id == item.id
  end

  UI.Ask("Forget one stack?", BN.Speak("One Orb of Lost Memories takes one stack of %s away and brings a new choice of three.", item.echo.name) .. (item.wish and "\n\n" .. UI.EMBER .. BN.Tongue(
    "Your build wants this one.") .. "|r" or ""), "Swap it for an orb", function()
    if spare then
      BN.Swap.Start(item.id)
    else
      local ok, why = Echoes.Forget(item.id)

      if not ok then
        BN.Say(why or "That didn't work.")
      end
    end
  end, "Keep it", item.wish ~= nil)
end

local function Tome()
  local id = Echoes.TomeOf(part.item.echo)
  local name = part.item.echo.name

  if UnitLevel("player") == 1 and part.item.open ~= nil and BN.Call(BN.Part("PerkService", "IsTomeEchoDisabled"), id) ~= nil and part.item.known then
    BN.Call(BN.Part("PerkService", "ToggleTomeEcho"), id)
    BN.After(0.6, BN.Changed)
  else
    BN.OpenPage("farm", name)
  end
end

function page.build(frame)
  part.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value) view, chosen = value, nil BN.Changed() end, 22, true)
  part.search = UI.Input(frame, 0, -28, 270, 40, "Search: a name, or what it does", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)

  local roles = { { "", "For every role" } }

  for index, one in ipairs(BN.ROLES) do
    roles[index + 1] = { one[1], one[2] }
  end

  part.role = UI.Drop(frame, 276, -28, LEFT - 276, roles, function() return role end, function(value) role = value BN.Changed() end)

  local box = UI.Box(frame, 0, -54, LEFT, ROWS * LINE + 2)

  part.list = UI.List(box, 1, -1, LEFT - 2, ROWS, LINE, Row, Paint, function(item)
    chosen = item.echo.group
    BN.Changed()
  end)

  -- the one that you've picked
  local at = LEFT + 10
  local wide = INNER - at
  local card = UI.Box(frame, at, 0, wide, 300, 0.85, 0.55)

  part.card = card
  part.icon = UI.Icon(card, 12, -12, 40)
  part.name = UI.Line(card, "GameFontNormalLarge", 62, -12, wide - 74)
  part.how = UI.Line(card, "GameFontHighlightSmall", 62, -33, wide - 74)
  part.families = UI.Line(card, "GameFontHighlightSmall", 12, -60, wide - 24)
  part.families:SetTextColor(0.72, 0.66, 0.75)
  part.text = UI.Label(card, "GameFontHighlightSmall", 12, -78, wide - 24)
  part.text:SetHeight(118)
  part.text:SetJustifyV("TOP")
  part.state = UI.Label(card, "GameFontHighlightSmall", 12, -200, wide - 24)
  part.state:SetHeight(26)

  local half = (wide - 30) / 2

  part.lock = UI.Button(card, "", 12, -232, half, function() BN.Locks.Set(part.item.echo.group, not part.item.kept) end, "plain", 26)
  UI.Tip(part.lock, "For your next life", "Ebonhold has up to six places that keep an Echo when a life ends.")
  part.swap = UI.Button(card, "Swap it for an orb", 18 + half, -232, half, Forget, "plain", 26)
  UI.Tip(part.swap, "Swap it for an orb", "One Orb of Lost Memories takes one stack away and brings a new choice of three. It asks before.")
  part.want = UI.Button(card, "", 12, -264, half, function()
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
  end, "quiet", 24)
  part.tome = UI.Button(card, "", 18 + half, -264, half, Tome, "quiet", 24)

  -- the places for the next life
  local shelf = UI.Box(frame, at, -308, wide, 122, 0.85, 0.4)

  part.shelf = shelf
  UI.Line(shelf, "GameFontNormal", 12, -9, wide - 24):SetText("For your next life")
  part.places = {}

  for index = 1, PLACES do
    local seat = CreateFrame("Button", nil, shelf)

    seat:SetPoint("TOPLEFT", 12 + (index - 1) * 46, -30)
    seat:SetWidth(40)
    seat:SetHeight(40)
    UI.Fill(seat, 0, 0, 0, 0.5)
    UI.Edge(seat, 0.5)
    seat.icon = UI.Icon(seat, 3, -3, 34)
    seat.lock = UI.Art(seat, "Lock", 11, -11, 18, 18, "OVERLAY")
    seat.lock:SetVertexColor(0.45, 0.4, 0.5)
    seat:SetScript("OnClick", function(self)
      if self.group then
        chosen = self.group
        BN.Changed()
      end
    end)
    UI.Tip(seat, function() return seat.title end, function() return seat.tip end)
    part.places[index] = seat
  end

  part.auto = UI.Tick(shelf, "Lock the important ones for me", 12, -80, wide - 24, function(on)
    BN.opt.locks = on
    BN.Changed()
  end)
  part.kept = UI.Line(shelf, "GameFontHighlightSmall", 12, -102, wide - 24)

  -- below
  part.sum = UI.Label(frame, "GameFontHighlightSmall", 2, -442, LEFT - 4)
  part.sum:SetHeight(26)
  part.builds = UI.Button(frame, "By the Tomes", at, -440, 92, function() BN.OpenPage("tomes") end, "quiet", 24)
  part.web = UI.Button(frame, "Moo's Web", at + 98, -440, 80, function() BN.OpenPage("web") end, "quiet", 24)
  part.theirs = UI.Button(frame, "Ebonhold's window", at + 184, -440, wide - 184, function() BN.Original("echoes") end, "quiet", 24)
  UI.Tip(part.theirs, "Ebonhold's window", "Its own window for Echoes, with the loadouts.")
end

function page.show(more)
  if more == "build" or more == "all" or more == "mine" then
    view = more
  end

  Echoes.Learn()
end

function page.refresh()
  local build, mine, all = BN.Build(), Echoes.Mine()
  local count, places, locked = BN.Locks.State()
  local list = Items(build, mine, locked)
  local item

  part.views:Refresh()
  part.role:Refresh()
  part.list.selected = nil

  for _, one in ipairs(list) do
    if one.echo.group == chosen then
      item = one
    end
  end

  -- it may be on another view now, for example after it was swapped
  if not item and chosen and Echoes.Echo(chosen) then
    local id, have, quality = Best(Echoes.Echo(chosen), mine)

    item = { echo = Echoes.Echo(chosen), id = id, spell = id, count = have, quality = quality, kept = locked[chosen] ~= nil, open = Echoes.Unlocked(Echoes.Echo(chosen)) }

    for place, wish in ipairs(build and build.echoes or {}) do
      if wish.g == chosen then
        item.wish, item.place = wish, place
      end
    end
  end

  item = item or list[1]
  part.list.selected = item
  part.list:Set(list, view == "build" and (build and "Your build has all of its Echoes." or "Follow a build first, on the page By the Tomes. Then this shows what it still wants.") or view == "mine" and words == "" and role == "" and
    "You have no Echoes yet.\n\nThey come when you level up." or "Nothing has these words.")
  part.item = item
  UI.Show(part.card, item)

  if item then
    local echo = item.echo
    local tome = echo.tome and Echoes.TomeOf(echo)
    local found = tome and BN.Call(BN.Part("PerkService", "GetDiscoveredEchoes"))
    local off = tome and BN.Call(BN.Part("PerkService", "IsTomeEchoDisabled"), tome) and true or false

    item.known = type(found) == "table" and found[tome] and true or false
    part.icon:SetTexture(echo.icon)
    part.name:SetText(Echoes.Color(echo.name, item.quality))
    part.how:SetText((item.count > 0 and BN.Speak("You have %d of %d", item.count, echo.stacks) or BN.Tongue("You don't have it")) .. ", " .. lower(BN.Tongue(BN.QUALITY[item.quality] or "?")))
    part.families:SetText(table.concat(echo.families, ", "))
    part.text:SetText(BN.SpellText(item.id) or "")
    part.state:SetText(item.wish and UI.GREEN .. BN.Speak("Number %d on the list of your build.", item.place) .. "|r" or tome and off and UI.EMBER .. BN.Tongue("Its tome is switched off, so it doesn't come in this life.") .. "|r" or tome and
      not item.known and UI.EMBER .. BN.Tongue("It needs a tome that this character hasn't learned.") .. "|r" or build and UI.GREY .. BN.Tongue("Your build doesn't want it.") .. "|r" or "")
    part.lock:Words(item.kept and "Unlock it" or "Lock it")
    part.lock:Look(item.kept and "on" or "plain")
    part.lock:Usable((item.kept or item.count > 0) and places > 0 and not BN.Locks.Busy())
    part.swap:Usable(item.count > 0 and not item.kept and Echoes.Orbs() > 0 and not BN.Swap.On())
    part.want:Words(item.wish and "Take it off my build" or "Add it to my build")
    UI.Show(part.tome, tome)
    part.tome:Words(UnitLevel("player") == 1 and item.known and (off and "Switch its tome on" or "Switch its tome off") or "Where its tome drops")
  end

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
    seat.title, seat.tip = open and "A free place" or "Not open yet", open and "Pick an Echo that you have, and click \"Lock it\"." or "The next milestone of Soul Ashes opens one more place."
  end

  local rerolls, banishes, freezes = Echoes.Tools()

  part.auto:Set(BN.opt.locks)
  part.kept:SetText(places > 0 and BN.Speak("%d of %d places are taken.", count, places) or UI.GREY .. BN.Tongue("The server hasn't said how many places you have.") .. "|r")
  part.sum:SetText(format("%s, %s, %s, %s, %s.", BN.Plural(all or 0, "Echo", "Echoes"), BN.Plural(Echoes.Orbs(), "orb"), BN.Plural(rerolls, "reroll"), BN.Plural(banishes, "banish", "banishes"), BN.Plural(freezes, "freeze")) .. "\n" .. (build and
    BN.Speak("You follow %s.", build.name) or BN.Tongue("You don't follow a build yet.")))
  BN.HeadLine("")
end

page.parts = function() return setmetatable({ seats = part.places, acts = { part.lock, part.swap, part.want, part.tome } }, { __index = part }) end

BN.Page(page)
