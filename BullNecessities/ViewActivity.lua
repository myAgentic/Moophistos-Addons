-- The tiles to choose from, on Moo's Goals and at the very first start, and the whole side "Activities" of Moo's Goals.
-- BN.ActivityTiles(parent, x, y, wide, high, gap, get, pick): get() = the key of the one that's on, and of the one that waits for the end of a fight. pick(key). Returns a table with tiles and Refresh().
-- BN.ActivityPage(frame, wide): the same with what's on right now below it, and the way back.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Activity, Skin = BN.UI, BN.Activity, MooSkin
local floor = math.floor

local ROUND = 8                         -- the corners of a tile
local FACE = 32                         -- and how big his picture is in it
local FLAT = { play = true, everything = true } -- these two aren't activities, so they're flat rows next to the last tile, two in the height of one
local EDGE, GAP = 12, 8

local function Tile(parent, x, y, wide, high, one, pick)
  local flat = FLAT[one.key]
  local face = flat and 24 or FACE
  local tile = CreateFrame("Button", nil, parent)

  tile:SetPoint("TOPLEFT", x, y)
  tile:SetWidth(wide)
  tile:SetHeight(high)
  tile.key = one.key
  tile.back = UI.Soft(tile, nil, ROUND)
  tile.edge = UI.Edge(tile, 0.3)
  Skin.Fill(UI.Soft(tile, "HIGHLIGHT", ROUND), "veil")
  tile.moo = UI.Moo(tile, one.moo, EDGE, flat and (face - high) / 2 or -7, face)

  if flat then
    tile.name = UI.Line(tile, "GameFontNormal", EDGE + face + 8, (15 - high) / 2, 110)
  else
    tile.name = UI.Line(tile, "GameFontNormal", EDGE + FACE + 8, -15, wide - EDGE - FACE - 36)
  end

  tile.name:SetText(one.name)
  tile.mark = Skin.Fill(UI.Art(tile, "Tick", wide - 28, flat and (17 - high) / 2 or -15, 17, 17, "OVERLAY"), "goldink")

  if flat then
    tile.words = UI.Line(tile, "GameFontHighlightSmall", EDGE + face + 126, (12 - high) / 2, wide - EDGE - face - 160)
  else
    tile.words = UI.Label(tile, "GameFontHighlightSmall", EDGE, -44, wide - EDGE - 8)
  end

  tile:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    BN.Step("click", one.name)
    pick(one.key)
    BN.Changed()
  end)
  UI.Tip(tile, one.name, function()
    local names = {}

    for _, name in ipairs(one.modules or {}) do
      names[#names + 1] = BN.HasPage(name) and BN.Switch.There(name) and BN.Switch.Title(name) .. (BN.Switch.Never(name) and " " .. BN.Tongue("(switched off)") or "") or nil
    end

    return BN.Tongue(one.tip) .. (names[1] and "\n\n" .. BN.Tongue("Comes with it:") .. "\n" .. table.concat(names, "\n") or "")
  end)

  return tile
end

function BN.ActivityTiles(parent, x, y, wide, high, gap, get, pick)
  local view, place, flats = { tiles = {} }, 0, 0
  local low = floor((high - gap) / 2)

  for index, one in ipairs(Activity.LIST) do
    local column, row = place % 3, floor(place / 3)

    if FLAT[one.key] then
      view.tiles[index] = Tile(parent, x + column * (wide + gap), y - row * (high + gap) - flats * (low + gap), (3 - column) * (wide + gap) - gap, low, one, pick)
      flats = flats + 1
    else
      view.tiles[index] = Tile(parent, x + column * (wide + gap), y - row * (high + gap), wide, high, one, pick)
      place = place + 1
    end
  end

  function view:Refresh()
    local key, later = get()

    for index, tile in ipairs(self.tiles) do
      local on, waits = tile.key == key, tile.key == later

      UI.Show(tile.mark, on)
      Skin.Fill(tile.back, on and "raised" or "card")

      for _, line in ipairs(tile.edge) do
        Skin.Fill(line, (on or waits) and "gold" or "line", on and 0.9 or waits and 0.5 or nil)
      end

      Skin.Ink(tile.words, waits and "goldink" or on and "ink" or "soft")
      tile.words:SetText(waits and "Right after this fight" or Activity.LIST[index].tip)
    end
  end

  return view
end

-- The side "Activities"

local TILES_AT, TILE = 44, 78           -- where the tiles begin, and how high one is
local NOW_AT, NOW = 304, 76             -- the card below them
local SIDE = 168                        -- its buttons

function BN.ActivityPage(frame, wide)
  UI.Line(frame, "GameFontNormalLarge", 0, 0, wide - 166):SetText("What do you want to do?")

  local words = UI.Label(frame, "GameFontHighlightSmall", 0, -23, wide - 166)

  Skin.Ink(words, "soft")
  words:SetText("Pick one. What you need for it is here, and the rest gets out of your way.")

  local mods = UI.Button(frame, "Pick your modules", wide - 156, 0, 156, function() BN.OpenPage("settings", "modules") end, "quiet", 24)

  UI.Tip(mods, "Pick your modules", "Each of them one by one: always there, never there, or only when you do something that needs it.")

  local view = BN.ActivityTiles(frame, 0, -TILES_AT, floor((wide - 2 * GAP) / 3), TILE, GAP, Activity.Now, Activity.Do)
  local tiles = view.Refresh

  -- what's on right now, what rests, and the two ways from here
  local card = CreateFrame("Frame", nil, frame)
  local room = wide - SIDE - EDGE

  card:SetPoint("TOPLEFT", 0, -NOW_AT)
  card:SetWidth(wide)
  card:SetHeight(NOW)
  card:EnableMouse(true)
  card.title = UI.Line(card, "GameFontNormal", 0, -2, room)
  card.here = UI.Line(card, "GameFontHighlightSmall", 0, -22, room)
  card.rest = UI.Line(card, "GameFontHighlightSmall", 0, -38, room)
  card.core = UI.Line(card, "GameFontHighlightSmall", 0, -60, wide)
  Skin.Ink(card.here, "ink")
  Skin.Ink(card.rest, "soft")
  Skin.Ink(card.core, "soft")
  card.core:SetText("Always there: Moo Chat, your builds and rerolls, loot and vendors, Moo's Meter and your objectives.")
  card.go = UI.Button(card, "", wide - SIDE, 0, SIDE, function()
    local name = Activity.Page((Activity.Now()))

    if name then
      BN.OpenPage(name)
    end
  end, "main", 26)
  card.back = UI.Button(card, "Back to everything", wide - SIDE, -32, SIDE, function() Activity.Do("everything") end, "quiet", 22)
  UI.Tip(card.back, "Back to everything", "All of your modules at once, as if you had never picked anything.")
  UI.Tip(card, function() return Activity.On() and "Paused right now" or nil end, function()
    local names = Activity.Asleep()

    return (names[1] and table.concat(names, ", ") .. "\n\n" or "") .. BN.Tongue("They keep their settings and all that they know. Open one in any way, with its command, a link or the search, and it's back at once. Contracts that are done still pay.")
  end)
  view.card, view.mods = card, mods

  function view:Refresh()
    tiles(self)

    local key, on = Activity.Now(), Activity.On()
    local page, name = Activity.Page(key), nil

    for _, one in ipairs(Activity.LIST) do
      name = one.key == key and one.name or name
    end

    card.title:SetText(BN.Speak("Right now: %s", BN.Tongue(name)))

    if on then
      local here, count = Activity.Brings(key), Activity.Resting()

      for _, one in ipairs(Activity.Extra()) do
        here[#here + 1] = one
      end

      card.here:SetText(here[1] and BN.Speak("Here for you: %s", table.concat(here, ", ")) or "Only the basics.")
      card.rest:SetText(count == 1 and "One module is paused. Nothing is lost: open it, and it's back." or BN.Speak("%d modules are paused. Nothing is lost: open one, and it's back.", count))
    else
      card.here:SetText("Pick something above, and what you don't need for it is paused until you open it.")
      card.rest:SetText("")
    end

    UI.Show(card.go, page)
    UI.Show(card.back, on)

    if page then
      card.go:Words(BN.Speak("Open %s", BN.Switch.Title(page)))
    end
  end

  return view
end
