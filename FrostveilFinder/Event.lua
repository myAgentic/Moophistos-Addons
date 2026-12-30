-- The rest of the event: the merchant, the world bosses, and how long your bonus lasts. A page of its own in the window; a
-- click there puts a pin on the map and points the arrow at it. When the bosses come back is in Bosses.lua.
--
-- What they sell and drop is from Ebonhold's changelog of December 24. It only names the zones of the bosses. Where exactly
-- players met them is from the post "Christmas World bosses" in #players-forum on Discord.

local _, FF = ...
local CreateFrame = MooSize.Frame

local ceil, floor = math.ceil, math.floor
local find, format, match = string.find, string.format, string.match

local MERCHANT, SKULL = "Interface\\GossipFrame\\VendorGossipIcon", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"
local MONEY = "Frostflake"
local BOSS_MONEY = 30                   -- Frostflakes from a boss, more than anything else gives at once
local ARRIVED, GONE = 15, 60            -- yards from a place: you have been there, and you went on
local DAY = 86400
local GREEN, GOLD = "|cff60e070", "|cffffd100"

local WARES = {
  { "Reins of the Frostveil Reindeer", 150 }, { "Evergreen Cleaver", 100 }, { "Garland of the Great Tree", 100 },
  { "Icicle Lance", 100 }, { "Snowman Smasher", 60 }, { "Candy Cane Shiv", 60 }, { "Treetop Star", 60 },
  { "Present Popper", 60 }, { "Gingerbread Rolling Pin", 60 }, { "Tabard of the Frostveil", 40 },
  { "Clockwork Rocket Bot", 40 }, { "Frostveil Disguise Kit", 30 }, { "Crashin' Thrashin' Racer Controller", 30 },
  { "Red or Green Frostveil Clothes", 25 }, { "Jingling Bell", 25 }, { "Snowman Kit", 25 },
  { "Red or Green Frostveil Hat", 15 }, { "Frostveil Boots", 15 }, { "Fresh Holly", 15 }, { "Mistletoe", 15 },
  { "Handful of Snowflakes", 15 },
}

-- rough: only about there. The numbers are used in messages, so never change one. word: what is in his name for sure, see Bosses.lua.
-- The Greench stands where the game's own Greench of Winter Veil does, to the yard; twin: that one may be there as well.
local PLACES = {
  { id = "noelle", number = 7, name = "Noelle Frostmantle", file = "Dalaran", px = 50, py = 50, rough = true,
    hint = "Somewhere in the city. As soon as somebody with this addon talks to her, everybody's pin moves to where she stands." },
  { id = "winter", number = 1, name = "Tormented Greatfather Winter", word = "Greatfather Winter", file = "CrystalsongForest", px = 30.3, py = 38.4, rough = true,
    hint = "On the ground under Dalaran." },
  { id = "greench", number = 2, name = "The Abominable Greench", word = "Abominable", twin = true, file = "Alterac", px = 40.8,
    py = 67.8, hint = "Outside Growless Cave.", extra = "He also drops a Mechanical Greench (5%)." },
  { id = "krampus", number = 3, name = "Krampus", word = "Krampus", file = "Winterspring", px = 49.5, py = 9.5, rough = true,
    hint = "Near Frostsaber Rock." },
  { id = "snowman", number = 4, name = "The Snowman King", word = "Snowman", file = "DunMorogh", px = 54, py = 57 },
  { id = "toybot", number = 5, name = "Smokywood Haywire Toybot", word = "Toybot", file = "Tanaris", px = 39, py = 56, rough = true,
    hint = "In the ogre camp, the Dunemaul Compound." },
  { id = "metzen", number = 6, name = "Tormented Metzen", word = "Metzen", file = "TheStormPeaks", px = 42, py = 38 },
}

local page
local places = {}

local function Me()
  return UnitName("player") .. "-" .. GetRealmName()
end

local function Money()
  return GetItemCount(MONEY) or 0
end

-- bosses give loot once a day to every character

local function Looted(place)
  local mine = FF.db.looted[Me()]

  return mine and (mine[place.id] or 0) > time() or false
end

FF.Looted = Looted

local function SetLooted(place, on)
  local who = Me()

  FF.db.looted[who] = FF.db.looted[who] or {}
  FF.db.looted[who][place.id] = on and time() + (GetQuestResetTime() or DAY) or nil
end

-- pins

local function Place(place, px, py)
  place.px, place.py = px, py
  place.x, place.y = FF.World(place.zone, px, py)
  FF.changed = FF.changed + 1
end

-- One of them turned out to stand exactly there. near: yards from where he should be. heard: somebody else says so, which only counts
-- while you don't know it yourself. Returns whether that was news.
function FF.FoundPlace(place, px, py, near, heard)
  local x, y = FF.World(place.zone, px, py)

  if heard and not place.rough or px > 100 or py > 100 or near and FF.Yards(place, x, y) > near then
    return false
  end

  FF.db.moved[place.id] = { px, py, heard }
  place.rough, place.hint, place.heard = nil, nil, heard
  Place(place, px, py)

  return true
end

-- the game spells him differently than Ebonhold's changelog
function FF.Rename(place, name)
  FF.db.names[place.id] = name
  place.name, place.near.name = name, name
  FF.changed = FF.changed + 1
end

function FF.PlaceById(id)
  for _, place in ipairs(places) do
    if place.id == id then
      return place
    end
  end

  return nil
end

function FF.IsBoss(place)
  return place.icon == SKULL
end

function FF.PlaceNumbered(number)
  for _, place in ipairs(places) do
    if place.number == number then
      return place
    end
  end

  return nil
end

-- "krampus", "king", "winter", in small letters
function FF.PlaceNamed(text)
  for _, place in ipairs(places) do
    if #text > 3 and (place.id == text or find(string.lower(place.name), text, 1, true)) then
      return place
    end
  end

  return nil
end

function FF.Bosses()
  local list = {}

  for index = 2, #places do
    list[index - 1] = places[index]
  end

  return list
end

-- what you pinned on a continent
function FF.Pinned(m)
  local list = {}

  for _, place in ipairs(places) do
    if place.m == m and FF.db.pins[place.id] then
      list[#list + 1] = place
    end
  end

  return list
end

local function Unpin(place)
  FF.db.pins[place.id] = nil
  FF.changed = FF.changed + 1

  if FF.IsChosen(place) then
    FF.Unchoose()
  end

  FF.Say("no more pin for %s.", place.name)
end

-- a click on one of them, in the window or on its pin
function FF.PickPlace(place, which)
  if which == "RightButton" and place.icon == SKULL and not IsShiftKeyDown() then
    SetLooted(place, not Looted(place))
    FF.Say(Looted(place) and "%s: looted today." or "%s: not looted yet.", place.name)
  elseif which == "RightButton" then
    Unpin(place)
  elseif IsControlKeyDown() then
    FF.db.pins[place.id] = true

    if FF.TravelNear(place) then
      FF.Choose(place, true)
    end
  elseif IsShiftKeyDown() then
    FF.db.pins[place.id] = true
    FF.Track(place)
  elseif FF.db.pins[place.id] and FF.IsChosen(place) then
    Unpin(place)
  else
    FF.db.pins[place.id] = true
    FF.changed = FF.changed + 1

    if FF.Choose(place, true) then
      local _, _, _, m = FF.Here()

      FF.Say("%s is on your map now, %s, and the arrow points there%s. Another click removes the pin.", place.name,
        FF.Where(place), m and m ~= place.m and " once you are on that continent" or "")
    end
  end
end

function FF.TipPlace(tooltip, place)
  tooltip:SetText(GOLD .. place.name .. "|r")
  tooltip:AddLine((place.rough and "About " or "") .. FF.Where(place), 1, 1, 1)

  if place.hint then
    tooltip:AddLine(place.hint, 1, 0.82, 0.45)
  end

  if place.icon == SKULL then
    FF.TipBoss(tooltip, place.id)
    tooltip:AddLine("World boss, level 80, for raids of up to 40 players. Only in Normal, not in Torment.", 0.7, 0.7, 0.7, 1)
    tooltip:AddLine("Drops 30 Frostflakes, 1 to 5 Winter Veil treats or toys, and sometimes (10%) a Winter Veil pet or toy. "
      .. (place.extra or "") .. " The Hero's Call Board has a contract for him, too.", 0.7, 0.7, 0.7, 1)
    tooltip:AddLine(Looted(place) and "You looted this one today." or "Once a day for each character. Not looted yet.",
      0.38, 0.88, 0.44)
  else
    local money = Money()

    tooltip:AddLine(format("Sells for Frostflakes, you have %d:", money), 0.7, 0.7, 0.7)

    for _, ware in ipairs(WARES) do
      tooltip:AddLine(format("%s%d  %s|r", ware[2] <= money and GREEN or "|cffffffff", ware[2], ware[1]))
    end

    tooltip:AddLine("The weapons are item level 239.", 0.7, 0.7, 0.7)
  end

  local travels = FF.TipTravel(tooltip, place)

  tooltip:AddLine(FF.db.pins[place.id] and FF.IsChosen(place) and "Click removes the pin."
    or "Click for a pin on the map and the arrow, Shift+click to look out for " .. place.name .. " as well.", 0.5, 0.84, 1, 1)

  if travels then
    tooltip:AddLine("Ctrl+click travels to that waystone.", 0.5, 0.84, 1)
  end

  if place.icon == SKULL then
    tooltip:AddLine("Right-click marks it as looted today, or takes that back.", 0.5, 0.84, 1)
  end
end

-- true when the arrow has done its job there
function FF.BeenThere(place, yards)
  if yards <= ARRIVED then
    place.visited = true
  elseif place.visited and yards > GONE then
    place.visited = nil
    return true
  end

  return false
end

-- the page in the window

local LINE = 28                         -- height of a boss, two lines of text
local LINK = 112                        -- width of the link that travels there

local function Left(seconds)
  if seconds >= DAY then
    return format("%d d %d h", floor(seconds / DAY), floor(seconds % DAY / 3600))
  elseif seconds >= 3600 then
    return format("%d h %d min", floor(seconds / 3600), floor(seconds % 3600 / 60))
  end

  return format("%d min", ceil(seconds / 60))
end

function FF.RefreshEvent()
  local bonus, gifts, needed = FF.Bonus(), FF.Gifts()

  page.bonus:SetText(bonus and format("Soul Ashes bonus: %s left. Every opening makes it 7 days again.", Left(bonus))
    or "Every Gift or Present gives your account +10% Soul Ashes for 7 days.")
  page.title:SetText(gifts and format("%d of %d Gifts for the title \"of the Frostveil\".", gifts, needed or 100)
    or "100 Gifts give you the title \"of the Frostveil\".")

  for index, place in ipairs(places) do
    local row = page.rows[index]
    local groups = index > 1 and FF.GroupCount(place) or 0
    local stone = FF.Waystone(place)

    row.spot = place
    row.left:SetText((FF.db.pins[place.id] and GOLD or "") .. place.name .. (FF.db.pins[place.id] and "|r" or "")
      .. (place.icon == SKULL and Looted(place) and GREEN .. " looted|r" or ""))
    row.right:SetText(index > 1 and FF.BossWord(place.id) or "")
    row.below:SetText((place.rough and "about " or "") .. FF.Where(place)
      .. (groups > 0 and GREEN .. format(", %d %s|r", groups, groups == 1 and "group" or "groups") or ""))
    row.link.text:SetText(stone and "TP: " .. stone.short or "")
  end

  page.money:SetText(format("You have %d Frostflakes. Hover over her to see what she sells.", Money()))
end

-- a merchant or boss: like every row, with a second line and a link to the nearest waystone
local function PlaceRow(y)
  local ui = FF.ui
  local row = ui.Row(page, y)
  local link = CreateFrame("Button", nil, row)

  row:SetHeight(LINE - 1)
  row.below = ui.Text(row, "GameFontDisableSmall", 4, -14, ui.INNER - LINK)
  link:SetPoint("BOTTOMRIGHT", -4, 0)
  link:SetWidth(LINK)
  link:SetHeight(13)
  link.text = ui.Text(link, "GameFontDisableSmall", 0, 0, LINK, "RIGHT")
  link.text:SetTextColor(0.5, 0.84, 1)
  link:SetScript("OnClick", function() FF.TravelNear(row.spot) end)
  link:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText("Travel close to " .. row.spot.name)

    if FF.TipTravel(GameTooltip, row.spot) then
      GameTooltip:AddLine("Click to go there. Stand still until the cast is done.", 0.5, 0.84, 1)
    end

    GameTooltip:Show()
  end)
  link:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row.link = link

  return row
end

function FF.BuildEvent(parent, y)
  local ui = FF.ui

  page = parent
  page.rows = {}
  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, ui.INNER):SetText("FROSTVEIL, DECEMBER 24 TO JANUARY 2")
  page.bonus = ui.Text(page, "GameFontHighlightSmall", ui.PAD, y - 15, ui.INNER)
  page.title = ui.Text(page, "GameFontHighlightSmall", ui.PAD, y - 30, ui.INNER)

  y = y - 52
  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, ui.INNER):SetText("Merchant")
  page.rows[1] = PlaceRow(y - 14)
  page.money = ui.Text(page, "GameFontDisableSmall", ui.PAD, y - 14 - LINE, ui.INNER)

  y = y - 14 - LINE - 24
  ui.Text(page, "GameFontDisableSmall", ui.PAD, y, ui.INNER):SetText("World bosses, loot once a day, only in Normal")

  for index = 2, #PLACES do
    page.rows[index] = PlaceRow(y - 14 - (index - 2) * LINE)
  end

  y = y - 14 - (#PLACES - 1) * LINE - 8

  for index, line in ipairs({ "Put a boss on target, alive or dead, and everybody knows.",
    "The times are predictions, they get better with every kill.",
    "Click: pin and arrow. Shift+click: also look out for him.",
    "Ctrl+click: travel close to him. Right-click: looted for today." }) do
    ui.Text(page, "GameFontDisableSmall", ui.PAD, y - (index - 1) * 14, ui.INNER):SetText(line)
  end

  -- what the walkthrough points at
  page.pieces = { merchant = { page.rows[1] }, bosses = { select(2, unpack(page.rows)) } }
end

local events = {}

-- whoever talks to her knows where she stands
function events.MERCHANT_SHOW()
  local place = places[1]
  local x, y, _, m = FF.Here()

  if UnitName("npc") == place.name and x and FF.Inside(place.zone, m, x, y) then
    local px, py = FF.Percent(place.zone, x, y)
    local news = place.rough

    if FF.FoundPlace(place, px, py) and news then
      FF.TellPlace(place)
    end
  end
end

-- "You receive loot: [Frostflake]x30."
function events.CHAT_MSG_LOOT(text)
  local count = match(text, "%[" .. MONEY .. "%]|h|rx(%d+)")

  if tonumber(count or 0) < BOSS_MONEY then
    return
  end

  for _, place in ipairs(places) do
    if place.icon == SKULL and place.zone == FF.zone and not Looted(place) then
      SetLooted(place, true)
      FF.LootedBoss(place)
      FF.Say("%s: looted today.", place.name)
    end
  end
end

function FF.StartEvent()
  for index, place in ipairs(PLACES) do
    local moved = FF.db.moved[place.id]

    place.zone = FF.ZONES[place.file]
    place.name = FF.db.names[place.id] or place.name
    place.m, place.key, place.kind, place.source = place.zone[3], "place:" .. place.id, "e", "place"
    place.icon = index == 1 and MERCHANT or SKULL
    place.near = { name = place.name, yards = 0 }
    place.rough, place.hint, place.heard = not moved and place.rough or nil, not moved and place.hint or nil, moved and moved[3]
    places[index] = place
    Place(place, moved and moved[1] or place.px, moved and moved[2] or place.py)
  end

  local frame = CreateFrame("Frame")

  for event in pairs(events) do
    frame:RegisterEvent(event)
  end

  frame:SetScript("OnEvent", function(_, event, ...)
    events[event](...)
  end)
  FF.StartBosses(FF.Bosses())
end
