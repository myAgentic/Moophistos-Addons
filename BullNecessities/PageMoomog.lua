-- Moomog: the looks of your gear. Your character at the left, the places next to it, and every look that you have for the one that you've picked. A click tries it on, and nothing costs anything before you
-- press the big button. It opens in the place of Ebonhold's page Transmogrification, see Instead.lua and Looks.lua.

local _, BN = ...

local UI, Looks = BN.UI, BN.Looks
local format, lower, max = string.format, string.lower, math.max

local WIDE, HIGH = 900, 580
local INNER = WIDE - 28
local MIRROR, SEATS = 246, 232          -- how wide the character and the places are
local TALL, SEAT = 434, 31
local ROWS, LINE = 19, 21
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }

local page = { name = "moomog", label = "Moomog", moo = 16, big = { WIDE, HIGH } }
local part = {}
local slot, words, mine, armor = 1, "", true, 0
local kinds = {}                        -- slot -> the kind of weapon that somebody looks at
local dressed                           -- what the character in the mirror wears, as one text
local outfit                            -- the number of the outfit in the dropdown

local function Name(id)
  local name, quality, icon = Looks.Name(id)

  return name and (COLORS[quality or 1] or "") .. name .. "|r" or UI.GREY .. BN.Tongue("Asking for its name...") .. "|r", icon
end

-- Puts everything on the character that one sees right now. The game only knows how to put things on, so it always begins with nothing.
local function Dress(again)
  local seen = {}

  for index, place in ipairs(Looks.PLACES) do
    seen[index] = tostring(Looks.Seen(place[1]))
  end

  local all = table.concat(seen, ",")

  if all == dressed and not again then
    return
  end

  dressed = all
  part.mirror:SetUnit("player")
  part.mirror:Undress()

  for _, place in ipairs(Looks.PLACES) do
    local look = Looks.Seen(place[1])

    -- what's shot with only shows when nothing else is in the hands
    if type(look) == "number" and place[1] ~= 18 then
      part.mirror:TryOn("item:" .. look .. ":0:0:0:0:0:0:0")
    end
  end

  if slot == 18 and type(Looks.Seen(18)) == "number" then
    part.mirror:TryOn("item:" .. Looks.Seen(18) .. ":0:0:0:0:0:0:0")
  end
end

local function Turn(self)
  if self.from then
    self.facing = (self.facing or 0) + (GetCursorPosition() - self.from) / 90
    self.from = GetCursorPosition()
    self:SetFacing(self.facing)
  end
end

local function Seat(parent, index, place)
  local seat = CreateFrame("Button", nil, parent)

  seat:SetPoint("TOPLEFT", 1, -1 - (index - 1) * SEAT)
  seat:SetWidth(SEATS - 2)
  seat:SetHeight(SEAT)
  seat.lit = UI.Fill(seat, 0.91, 0.6, 0.29, 0.2)
  UI.Fill(seat, 1, 0.9, 0.7, 0.08, "HIGHLIGHT")
  seat.icon = UI.Icon(seat, 5, -3, 25)
  seat.what = UI.Line(seat, "GameFontHighlightSmall", 36, -3, 150)
  seat.what:SetTextColor(0.68, 0.62, 0.7)
  seat.name = UI.Line(seat, "GameFontHighlightSmall", 36, -16, 166)
  seat.back = CreateFrame("Button", nil, seat)
  seat.back:SetPoint("TOPRIGHT", -5, -7)
  seat.back:SetWidth(17)
  seat.back:SetHeight(17)
  UI.Art(seat.back, "Cross", 3, -3, 11, 11, "OVERLAY"):SetVertexColor(0.8, 0.7, 0.8)
  seat.back:SetScript("OnClick", function()
    local one = Looks.Now(place[1])

    -- what you're only trying goes first, and then the look that's on it
    Looks.Try(place[1], not (one.try or one.back) and one.on and "worn" or nil)
  end)
  UI.Tip(seat.back, function()
    local one = Looks.Now(place[1])

    return (one.try or one.back) and "Don't try it" or "Take this look off"
  end, function()
    local one = Looks.Now(place[1])

    return (one.try or one.back) and "Back to what it has been." or "Shows the item itself again. That's free, and it takes the button below."
  end)
  seat:SetScript("OnClick", function()
    slot = place[1]
    BN.Changed()
  end)
  seat:SetScript("OnEnter", function(self)
    local look = Looks.Seen(place[1])

    if type(look) == "number" then
      GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
      GameTooltip:SetHyperlink("item:" .. look)
      GameTooltip:Show()
    end
  end)
  seat:SetScript("OnLeave", function() GameTooltip:Hide() end)

  return seat
end

local function Row(row)
  row.icon = UI.Icon(row, 6, -2, 17)
  row.name = UI.Line(row, "GameFontHighlightSmall", 29, -4, 212)
  row.state = UI.Line(row, "GameFontHighlightSmall", 246, -4, 104, "RIGHT")
end

local function Paint(row, item)
  local name, icon

  if item.hide then
    name, icon = BN.Tongue("Show nothing here"), "Interface\\Icons\\INV_Misc_QuestionMark"
  else
    name, icon = Name(item.id)
  end

  local coins = not item.has and Looks.Coins(item.id)

  row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  row.icon:SetAlpha(item.has and 1 or 0.45)
  row.name:SetText(name)
  row.name:SetAlpha(item.has and 1 or 0.6)
  row.state:SetText(item.on and UI.GREEN .. BN.Tongue("on it") .. "|r" or item.try and coins and UI.GOLD .. BN.Speak("get it: %s", BN.Plural(coins, "coin")) .. "|r" or item.try and UI.GOLD .. BN.Tongue("you try it") .. "|r" or coins and UI.EMBER .. BN.Plural(coins, "coin") .. "|r" or not item.has and UI.GREY .. BN.Tongue(
    "not yet") .. "|r" or "")
end

-- the outfit's name goes into a box, and then it's saved
local function Save()
  local list, most = Looks.Outfits()
  local old

  for _, one in ipairs(list) do
    old = one[1] == outfit and one or old
  end

  UI.CodeBox("Save this outfit", "Everything that you see on your character now, under a name. The name of one that you have already changes that one.", old and old[2] or "", "Save", function(text)
    local name = BN.Clean(text, 24)
    local id

    for _, one in ipairs(list) do
      id = lower(one[2]) == lower(name) and one[1] or id
    end

    if name == "" then
      return false
    elseif not id and #list >= most then
      BN.Say("You have %d outfits, that's all that Ebonhold keeps. Take the name of an old one to change it.", most)

      return false
    end

    Looks.SaveOutfit(name, id)
    BN.Say("%s is saved.", name)
  end)
end

local function Outfits()
  local list = { { 0, "My outfits" } }

  for _, one in ipairs((Looks.Outfits())) do
    list[#list + 1] = one
  end

  return list
end

function page.build(frame)
  local glass = UI.Box(frame, 0, 0, MIRROR, TALL, 0.9, 0.55)
  local mirror = CreateFrame("DressUpModel", nil, glass)

  part.mirror = mirror
  mirror:SetPoint("TOPLEFT", 4, -4)
  mirror:SetPoint("BOTTOMRIGHT", -4, 4)
  mirror:EnableMouse(true)
  mirror:SetScript("OnMouseDown", function(self) self.from = GetCursorPosition() end)
  mirror:SetScript("OnMouseUp", function(self) self.from = nil end)
  mirror:SetScript("OnUpdate", Turn)
  -- the game forgets the clothes when the window was away
  mirror:SetScript("OnShow", function() dressed = nil end)
  part.hint = UI.Line(glass, "GameFontHighlightSmall", 8, 18 - TALL, MIRROR - 16, "CENTER")
  part.hint:SetTextColor(0.6, 0.55, 0.62)
  part.hint:SetText("Drag to turn")

  local at = MIRROR + 8
  local seats = UI.Box(frame, at, 0, SEATS, TALL)

  part.seats = {}

  for index, place in ipairs(Looks.PLACES) do
    part.seats[index] = Seat(seats, index, place)
  end

  part.places = seats
  at = at + SEATS + 8

  local wide = INNER - at

  part.title = UI.Line(frame, "GameFontNormal", at + 2, -4, 110)
  part.mine = UI.Tick(frame, "Only those that I have", at + 118, 0, wide - 118, function(on)
    mine = on
    BN.Changed()
  end)
  part.search = UI.Input(frame, at, -24, wide - 132, 40, "Search looks", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)
  part.kind = UI.Drop(frame, INNER - 126, -24, 126, function() return type(Looks.Place(slot)[3]) == "number" and Looks.ARMOR or Looks.Kinds(slot) end, function()
    return type(Looks.Place(slot)[3]) == "number" and armor or kinds[slot]
  end, function(value)
    if type(Looks.Place(slot)[3]) == "number" then
      armor = value
    else
      kinds[slot] = value
    end

    BN.Changed()
  end)

  local box = UI.Box(frame, at, -48, wide, TALL - 48)

  part.box = box
  part.list = UI.List(box, 1, -1, wide - 2, 18, LINE, Row, Paint, function(item)
    if item.has or not Looks.Coins(item.id) then
      Looks.Try(slot, item.hide and "none" or item.id)
    else
      -- a look that can be bought is tried on first, and the second click asks for the coins
      if item.try then
        Looks.Unlock(item.id)
      end

      Looks.Try(slot, item.id)
    end
  end)

  -- below: outfits, and what it costs
  part.outfits = UI.Drop(frame, 0, -444, 150, Outfits, function() return outfit or 0 end, function(value)
    outfit = value ~= 0 and value or nil

    if outfit then
      Looks.TryOutfit(outfit)
    end

    BN.Changed()
  end, 24)
  UI.Tip(part.outfits, "My outfits", "Pick one to try it on. The big button puts it on.")
  part.save = UI.Button(frame, "Save as an outfit", 156, -444, 118, Save, "quiet", 24)
  part.drop = UI.Button(frame, "Delete", 280, -444, 62, function()
    local id = outfit

    UI.Ask("Delete this outfit?", "Your looks stay as they are, only the saved outfit goes.", "Delete it", function()
      Looks.DropOutfit(id)
      outfit = nil
    end, "Keep it", true)
  end, "quiet", 24)
  part.cost = UI.Label(frame, "GameFontHighlightSmall", 2, -476, 480)
  part.cost:SetHeight(28)
  part.reset = UI.Button(frame, "Don't try anything", INNER - 380, -444, 128, Looks.Reset, "plain", 28)
  part.apply = UI.Button(frame, "", INNER - 246, -444, 246, function()
    local cost, count = Looks.Cost()

    UI.Ask("Put these looks on?", BN.Speak("%s for %s.", BN.Plural(count, "look"), BN.Money(cost)), "Put them on", function()
      -- the gold may be in the Warband bank
      BN.Pay(cost, cost, function(paid)
        if paid then
          Looks.Apply()
        else
          BN.Say("There's not enough gold.")
        end
      end)
    end, "Not now")
  end, "main", 28)
  part.bare = UI.Button(frame, "Take all looks off", INNER - 246, -478, 122, function()
    UI.Ask("Take all looks off?", "Your gear looks like itself again. That's free, but putting the looks back on costs gold.", "Take them off", Looks.Bare, "Keep them", true)
  end, "quiet", 22)
  part.theirs = UI.Button(frame, "Ebonhold's window", INNER - 118, -478, 118, function() BN.Original("looks") end, "quiet", 22)
  UI.Tip(part.theirs, "Ebonhold's window", "Its own page for looks, also with the glows for weapons.")
end

function page.show()
  local store = _G.ezCollections

  -- a fresh list of what you have
  if type(store) == "table" and type(store.RequestCollections) == "function" then
    BN.Call(store.RequestCollections, store, "")
  end

  dressed = nil
end

function page.refresh()
  local ready = Looks.Ready()

  for index, place in ipairs(Looks.PLACES) do
    local seat, one, seen = part.seats[index], Looks.Now(place[1]), Looks.Seen(place[1])
    local name, icon

    if type(seen) == "number" then
      name, icon = Name(seen)
    end

    UI.Show(seat.lit, slot == place[1])
    seat.what:SetText(BN.Tongue(place[2]) .. ((one.try or one.back) and ", " .. UI.GOLD .. BN.Tongue("you try it") .. "|r" or one.on and ", " .. UI.GREEN .. BN.Tongue("a look is on it") .. "|r" or ""))
    seat.name:SetText(seen == "none" and UI.GREY .. BN.Tongue("shows nothing") .. "|r" or name or UI.GREY .. BN.Tongue("nothing worn") .. "|r")
    seat.icon:SetTexture(icon or type(seen) == "number" and "Interface\\Icons\\INV_Misc_QuestionMark" or "Interface\\PaperDoll\\UI-Backpack-EmptySlot")
    UI.Show(seat.back, one.try or one.back or one.on)
  end

  local place = Looks.Place(slot)
  local weapon = type(place[3]) ~= "number"
  local all = weapon and Looks.Kinds(slot) or {}
  local there = false

  for _, one in ipairs(all) do
    there = there or one[1] == kinds[slot]
  end

  -- the kind of what you wear there comes first
  if weapon and not there then
    local seen, store = Looks.Seen(slot), _G.ezCollections
    local row = type(seen) == "number" and ready and BN.Call(store.GetAppearanceSourceRow, store, seen) or nil

    kinds[slot] = row and row.category or all[1] and all[1][1] or nil
  end

  local list = Looks.List(slot, kinds[slot], mine, weapon and 0 or armor, words)
  local now, have = Looks.Now(slot), 0

  part.list.selected = nil

  for _, item in ipairs(list) do
    local id = item.hide and "none" or item.id

    item.on, item.try = now.on == id and not now.try and not now.back, now.try == id
    item.hover = not item.hide and function(tip) UI.ItemTip(tip, item.id) end or nil
    have = have + (item.has and not item.hide and 1 or 0)

    if item.on or item.try then
      part.list.selected = item
    end
  end

  part.title:SetText(BN.Tongue(place[2]))
  part.mine:Set(mine)
  part.kind:Refresh()
  part.list:Set(list, not ready and "Ebonhold's addon hasn't told me its looks yet." or words ~= "" and "Nothing has these words. I only find names that the game knows already, and I'm asking for the others." or mine and
    "You have no look for this place yet.\n\nEvery item that you've had teaches its look." or "Nothing here.")

  local cost, count, owned = Looks.Cost()
  local list_, most, on = Looks.Outfits()

  -- the one that you have on stands in the dropdown, until you pick another one
  if not outfit and on and count == 0 then
    outfit = on
  end

  part.outfits:Refresh()
  UI.Show(part.outfits, ready)
  UI.Show(part.save, ready)
  UI.Show(part.drop, outfit)
  part.reset:Usable(count > 0 or not owned)
  part.apply:Words(count > 0 and BN.Speak("Put it on for %s", (string.gsub(string.gsub(BN.Money(cost), "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))) or "Nothing to change")
  part.apply:Usable(count > 0 and BN.CanPay(cost))
  part.cost:SetText(count == 0 and (not owned and UI.EMBER .. BN.Tongue("You don't have the looks that you try on. Look at them, but they can't be put on yet.") .. "|r" or UI.GREY .. BN.Tongue(
    "Click a look to try it on. Nothing costs anything before you press the button.") .. "|r") or BN.Speak("%s would change.", BN.Plural(count, "place")) .. (not owned and " " .. UI.EMBER .. BN.Tongue("The looks that you don't have stay off.") ..
    "|r" or "") .. (BN.CanPay(cost) and "" or " " .. UI.EMBER .. BN.Tongue("You don't have enough gold for it.") .. "|r"))
  Dress()
  BN.HeadLine(#list_ > 0 and BN.Speak("%d of %d outfits", #list_, max(most, #list_)) or "")
end

page.parts = function() return setmetatable({ pays = part.apply and { part.reset, part.apply }, sets = part.outfits and { part.outfits, part.save } }, { __index = part }) end

BN.Page(page)

for _, event in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY" }) do
  BN.On(event, function()
    if BN.PageOpen("moomog") then
      BN.Changed()
    end
  end)
end
