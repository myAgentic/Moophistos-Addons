-- Moomog: the looks of your gear. Your character at the left, the places next to it, and every look that you have for the one that you've picked, or whole sets. A click tries it on, and nothing costs anything before you
-- press the big button. It opens in the place of Ebonhold's page Transmogrification, see Instead.lua and Looks.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Looks = BN.UI, BN.Looks
local format, lower, max = string.format, string.lower, math.max

local Skin = MooSkin

local WIDE, HIGH = 900, 584
local INNER = WIDE - 28
local MIRROR, SEATS = 246, 232          -- how wide the character and the places are
local TALL, SEAT = 424, 30
local ROWS, LINE = 15, 24
-- below that: what would change, and two rows of buttons
local SAYS, LOW, DEEP = -TALL - 3, -TALL - 32, -TALL - 64
local KEPT = 330                        -- how wide Ebonhold's outfits are
local COLORS = { [0] = "|cffa8a2ae", [1] = "|cffffffff", [2] = "|cff3fe03f", [3] = "|cff4fa3ff", [4] = "|cffc27bff", [5] = "|cffff9a33", [6] = "|cffe6cc80", [7] = "|cffe6cc80" }

local page = { name = "moomog", label = "Moomog", moo = 16, big = { WIDE, HIGH } }
local part = {}
local slot, words, mine, armor = 1, "", true, 0
local kinds = {}                        -- slot -> the kind of weapon that somebody looks at
local view = "looks"                    -- what the list has: "looks" for one place, "sets" of the game, or "mine", the sets of your own
local fit, whole = "class", false       -- whose sets, and only those that you have all of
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

  seat:SetPoint("TOPLEFT", 1, -2 - (index - 1) * SEAT)
  seat:SetWidth(SEATS - 2)
  seat:SetHeight(SEAT)
  seat.lit = UI.Picked(seat, "BORDER", SEAT)
  UI.Row(seat, "HIGHLIGHT", SEAT, "veil")
  seat.icon = UI.Icon(seat, 7, -4, 22)
  seat.what = UI.Line(seat, "GameFontHighlightSmall", 38, -2, 160)
  Skin.Ink(seat.what, "soft")
  seat.name = UI.Line(seat, "GameFontHighlightSmall", 38, -15, 164)
  seat.dash = UI.Line(seat, "GameFontHighlightSmall", SEATS - 42, -9, 30, "RIGHT")
  Skin.Ink(seat.dash, "faint")
  seat.dash:SetText("-")

  -- a place with nothing on it has one quiet line
  function seat:Bare(bare)
    if self.bare ~= bare then
      self.bare = bare
      self.what:SetPoint("TOPLEFT", 38, bare and -9 or -2)
      Skin.Ink(self.what, bare and "faint" or "soft")
      self.icon:SetAlpha(bare and 0.5 or 1)
      UI.Show(self.name, not bare)
      UI.Show(self.dash, bare)
    end
  end

  seat.back = CreateFrame("Button", nil, seat)
  seat.back:SetPoint("TOPRIGHT", -7, -7)
  seat.back:SetWidth(17)
  seat.back:SetHeight(17)
  Skin.Fill(UI.Art(seat.back, "Cross", 4, -4, 9, 9, "OVERLAY"), "soft")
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
  row.icon = UI.Icon(row, 6, -3, 18)
  row.name = UI.Line(row, "GameFontHighlightSmall", 31, -6, 210)
  row.state = UI.Line(row, "GameFontHighlightSmall", 246, -6, 104, "RIGHT")
  -- on a set of your own
  row.drop = CreateFrame("Button", nil, row)
  row.drop:SetPoint("TOPRIGHT", -5, -4)
  row.drop:SetWidth(17)
  row.drop:SetHeight(17)
  Skin.Fill(UI.Art(row.drop, "Cross", 4, -4, 9, 9, "OVERLAY"), "soft")
  row.drop:SetScript("OnClick", function()
    local set = row.item.set

    UI.Ask("Delete this set?", "Your looks stay as they are, only the saved set goes.", "Delete it", function() Looks.DropSet(set.own) end, "Keep it", true)
  end)
  UI.Tip(row.drop, "Delete this set", "It asks first.")
end

-- Torment's red for the Tormented ones, all others like the game colors them
local function Hue(set) return set.torment and UI.EMBER or COLORS[set.quality] or "" end

local function PaintSet(row, set)
  local all = set.have >= set.all

  row.icon:SetTexture(set.icon or "Interface\\Icons\\INV_Chest_Cloth_17")
  row.icon:SetAlpha(set.have > 0 and 1 or 0.45)
  row.name:SetText(Hue(set) .. Looks.SetName(set) .. "|r" .. (set.several and UI.GREY .. "  " .. set.level .. "|r" or ""))
  row.name:SetAlpha(set.have > 0 and 1 or 0.7)
  row.state:SetText((all and UI.WHITE or UI.GREY) .. set.have .. "/" .. set.all .. "|r")
end

local ARMOR = { "cloth", "leather", "mail", "plate" }

-- its tooltip: what it is, and which pieces you have
local function TellSet(tip, set)
  tip:SetText(Hue(set) .. Looks.SetName(set) .. "|r")

  if not set.own and not set.torment then
    tip:AddLine(BN.Speak("item level %d", set.level) .. (ARMOR[set.armor] and ", " .. BN.Tongue(ARMOR[set.armor]) or ""), 0.66, 0.62, 0.68)
  end

  for _, piece in ipairs(set.pieces) do
    local name = piece[2] == "none" and UI.GREY .. BN.Tongue("shows nothing") .. "|r" or Name(piece[2])

    tip:AddDoubleLine(name, piece[2] == "none" and "" or piece[4] and UI.GREEN .. BN.Tongue("you have it") .. "|r" or UI.GREY .. BN.Tongue("not yet") .. "|r")
  end

  -- a Tormented one: what it takes
  local deeds = Looks.Deeds(set)

  if deeds[1] then
    tip:AddLine(" ")
    tip:AddLine(BN.Speak("Comes with these achievements, for your whole account:"), 1, 0.82, 0, true)

    for _, deed in ipairs(deeds) do
      tip:AddDoubleLine(deed[1], (deed[2] and UI.GREEN or UI.GREY) .. BN.Plural(deed[3], "piece") .. "|r")
    end
  elseif set.torment then
    tip:AddLine(" ")
    tip:AddLine(BN.Speak("Comes with clearing its raid on Torment XX or higher."), 1, 0.82, 0, true)
  end
end

local function Paint(row, item)
  UI.Show(row.drop, item.set and item.set.own)
  row.state:SetWidth(item.set and item.set.own and 84 or 104)

  if item.set then
    return PaintSet(row, item.set)
  end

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
  row.state:SetText(item.on and UI.GREEN .. BN.Tongue("on it") .. "|r" or item.try and coins and UI.WHITE .. BN.Speak("get it: %s", BN.Tongue(BN.Plural(coins, "coin"))) .. "|r" or item.try and UI.GREY .. BN.Tongue("you try it") .. "|r" or coins and UI.WHITE .. BN.Plural(coins, "coin") .. "|r" or not item.has and UI.GREY .. BN.Tongue(
    "not yet") .. "|r" or "")
end

-- a set of your own: the name goes into a box, too
local function SaveSet()
  local old

  for _, set in ipairs(Looks.MySets()) do
    old = Looks.Wears(set) and set or old
  end

  UI.CodeBox("Save for all my characters", "Everything that you see on your character now, also what you only try on, under a name. All of your characters have it, and one click puts all of it on again. The name of one "
    .. "that you have already changes that one.", old and old.name or "", "Save", function(text)
    local name = BN.Clean(text, 24)

    if name == "" then
      return false
    elseif not Looks.SaveSet(name) then
      BN.Say("There's nothing to save, or you have 60 sets already.")

      return false
    end

    view = "mine"
    BN.Say("%s is saved.", name)
  end)
end

-- the outfit's name goes into a box, and then it's saved
local function Save()
  local list, most = Looks.Outfits()
  local old

  for _, one in ipairs(list) do
    old = one[1] == outfit and one or old
  end

  UI.CodeBox("Save in Ebonhold's outfits", "Everything that you see on your character now, under a name. The name of one that you have already changes that one.", old and old[2] or "", "Save", function(text)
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
  local list = { { 0, "Ebonhold's outfits" } }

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
  mirror:SetScript("OnMouseDown", function(self)
    self.from = GetCursorPosition()
    self:SetScript("OnUpdate", Turn)
  end)

  -- it only looks after the mouse while somebody turns it
  local function Rest(self)
    self.from = nil
    self:SetScript("OnUpdate", nil)
  end

  mirror:SetScript("OnMouseUp", Rest)
  mirror:SetScript("OnHide", Rest)
  -- the game forgets the clothes when the window was away
  mirror:SetScript("OnShow", function() dressed = nil end)
  part.hint = UI.Line(glass, "GameFontHighlightSmall", 8, 18 - TALL, MIRROR - 16, "CENTER")
  Skin.Ink(part.hint, "faint")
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

  -- one place, whole sets, or your own ones
  part.views = UI.Choice(frame, at, 0, { { "looks", "Single looks", 92, "All looks for the place that you've picked." }, { "sets", "Whole sets", 92, "The armor sets of the game. A click puts all of one on "
    .. "your character here, also what you don't have yet." }, { "mine", "My sets", 78, "What you've put together yourself. As many as you like, for all of your characters." } }, function()
      return view end, function(value)
    view = value
    BN.Changed()
  end, 20, true)
  part.mine = UI.Tick(frame, "Only mine", INNER - 100, -1, 100, function(on)
    if view == "sets" then
      whole = on
    else
      mine = on
    end

    BN.Changed()
  end)
  UI.Tip(part.mine, "Only mine", "Only looks that you have, or only sets that you have all of.")
  part.search = UI.Input(frame, at, -24, wide - 132, 40, "", function(value)
    words = lower(strtrim(value))
    BN.Changed()
  end)
  part.keep = UI.Button(frame, "Save for all my characters", at, -24, wide, SaveSet, "plain", 20)
  UI.Tip(part.keep, "Save for all my characters", "Everything on your character in the mirror, also what you only try on. Next time one click puts all of it on.")
  part.kind = UI.Drop(frame, INNER - 126, -24, 126, function()
    return view == "sets" and Looks.SETS or type(Looks.Place(slot)[3]) == "number" and Looks.ARMOR or Looks.Kinds(slot)
  end, function()
    if view == "sets" then
      return fit
    end

    return type(Looks.Place(slot)[3]) == "number" and armor or kinds[slot]
  end, function(value)
    if view == "sets" then
      fit = value
    elseif type(Looks.Place(slot)[3]) == "number" then
      armor = value
    else
      kinds[slot] = value
    end

    BN.Changed()
  end)

  local box = UI.Box(frame, at, -48, wide, TALL - 48)

  part.box = box
  part.empty = UI.Empty(box, wide, TALL - 48, page.moo)
  part.list = UI.List(box, 1, -4, wide - 2, ROWS, LINE, Row, Paint, function(item)
    if item.set then
      -- a second click takes it off again
      if Looks.Wears(item.set) then
        Looks.Reset()
      else
        Looks.TrySet(item.set)
      end
    elseif item.has or not Looks.Coins(item.id) then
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
  part.outfits = UI.Drop(frame, 0, LOW, KEPT, Outfits, function() return outfit or 0 end, function(value)
    outfit = value ~= 0 and value or nil

    if outfit then
      Looks.TryOutfit(outfit)
    end

    BN.Changed()
  end, 28)
  UI.Tip(part.outfits, "Ebonhold's outfits", function()
    local list, most = Looks.Outfits()

    return BN.Speak("%d of %d used", #list, max(most, #list)) .. "\n" .. BN.Tongue("Pick one to try it on. The big button puts it on.")
  end)
  part.save = UI.Button(frame, "Save in Ebonhold's outfits", 0, DEEP, KEPT, Save, "quiet", 24)
  UI.Tip(part.save, "Save in Ebonhold's outfits", "Everything that you see on your character now, under a name. The name of one that you have already changes that one.")
  part.drop = UI.Button(frame, "Delete", KEPT + 8, LOW, MIRROR + SEATS - KEPT, function()
    local id = outfit

    UI.Ask("Delete this outfit?", "Your looks stay as they are, only the saved outfit goes.", "Delete it", function()
      Looks.DropOutfit(id)
      outfit = nil
    end, "Keep it", true)
  end, "quiet", 28)
  UI.Tip(part.drop, function() return not outfit and "Pick an outfit first." end)
  part.cost = UI.Label(frame, "GameFontHighlightSmall", at, SAYS, wide)
  part.cost:SetHeight(26)
  part.cost:SetJustifyV("BOTTOM")

  -- the big button, and three quiet ones of the same width below it
  local third = (wide - 16) / 3

  part.reset = UI.Button(frame, "Undo all", at, DEEP, third, Looks.Reset, "quiet", 24)
  UI.Tip(part.reset, "Undo all", "Nothing that you've tried on stays on. Your character looks like before.")
  part.apply = UI.Button(frame, "", at, LOW, wide, function()
    local cost, count = Looks.Cost()

    UI.Ask("Put these looks on?", BN.Speak("%s for %s.", BN.Tongue(BN.Plural(count, "look")), BN.Money(cost)), "Put them on", function()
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
  -- when it's off, its tooltip says why
  UI.Tip(part.apply, function()
    local cost, count = Looks.Cost()

    return count == 0 and "Click a look to try it on. Trying is free, you only pay when you put it on." or not BN.CanPay(cost) and "You don't have enough gold for it."
  end)
  part.bare = UI.Button(frame, "Take all looks off", at + third + 8, DEEP, third, function()
    UI.Ask("Take all looks off?", "Your gear looks like itself again. That's free, but putting the looks back on costs gold.", "Take them off", Looks.Bare, "Keep them", true)
  end, "quiet", 24)
  part.theirs = UI.Button(frame, "Ebonhold's window", INNER - third, DEEP, third, function() BN.Switch.Theirs("moomog") end, "quiet", 24)
  UI.Tip(part.theirs, "Ebonhold's window", "Its own page for looks, also with the glows for weapons.")
end

function page.show()
  local store = _G.ezCollections

  -- a fresh list of what you have
  if type(store) == "table" and type(store.RequestCollections) == "function" then
    BN.Call(store.RequestCollections, store, "")
  end

  dressed = nil
  Looks.Recount()
end

-- the list of whole sets: the game's or your own ones
local function SetRows()
  local list = {}

  part.list.selected = nil

  for index, set in ipairs(view == "sets" and Looks.Sets(fit, words, whole) or Looks.MySets()) do
    list[index] = { set = set, hover = function(tip) TellSet(tip, set) end, tip = "Click: puts all of it on your character here. The big button makes that real, for the pieces that you have." }

    if Looks.Wears(set) then
      part.list.selected = list[index]
    end
  end

  return list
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
    seat.what:SetText(BN.Tongue(place[2]) .. ((one.try or one.back) and ", " .. BN.Tongue("you try it") or one.on and ", " .. UI.GREEN .. BN.Tongue("a look is on it") .. "|r" or ""))
    seat.name:SetText(seen == "none" and UI.GREY .. BN.Tongue("shows nothing") .. "|r" or name or "")
    seat:Bare(not seen)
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

  local many = view ~= "looks"
  local list = not many and Looks.List(slot, kinds[slot], mine, weapon and 0 or armor, words) or {}
  local now = Looks.Now(slot)

  part.list.selected = nil

  for _, item in ipairs(list) do
    local id = item.hide and "none" or item.id

    item.on, item.try = now.onLook == id and not now.try and not now.back, now.tryLook == id
    item.hover = not item.hide and function(tip) UI.ItemTip(tip, item.id) end or nil

    if item.on or item.try then
      part.list.selected = item
    end
  end

  if many then
    list = SetRows()
  end

  part.search.hint:SetText(view == "sets" and "Search sets" or BN.Speak("Search looks for: %s", BN.Tongue(place[2])))
  part.views:Refresh()

  if view == "sets" then
    part.mine:Set(whole)
  else
    part.mine:Set(mine)
  end

  -- without the looks there's only one thing to do, and that has the golden button
  part.empty:Set(not ready and "Ebonhold hasn't told me your looks yet. Open its window once, then I know them." or nil, "Open Ebonhold's window", function() BN.Switch.Theirs("moomog") end)

  for _, one in ipairs({ part.reset, part.apply, part.bare, part.theirs, part.cost }) do
    UI.Show(one, ready)
  end

  UI.Show(part.mine, ready and view ~= "mine")
  UI.Show(part.search, ready and view ~= "mine")
  UI.Show(part.kind, ready and view ~= "mine")
  UI.Show(part.keep, view == "mine" and ready)
  part.kind:Refresh()
  part.list:Set(list, ready and view == "mine" and "No set of your own yet.\n\nPick looks for some places, or put a whole set on, and save what you see. Then one click puts all of it on." or
    ready and many and "Nothing found. Untick \"Only mine\", or try another armor or other words." or not ready and "" or words ~= "" and "Nothing found yet. I'm still asking the server for some names, so look again in a moment." or mine and
    "You have no look for this place yet.\n\nEvery item that you've had teaches its look." or "Nothing here.")

  local cost, count, owned = Looks.Cost()
  local _, _, on = Looks.Outfits()

  -- the one that you have on stands in the dropdown, until you pick another one
  if not outfit and on and count == 0 then
    outfit = on
  end

  part.outfits:Refresh()
  UI.Show(part.outfits, ready)
  UI.Show(part.save, ready)
  UI.Show(part.drop, ready)
  part.drop:Usable(outfit)
  part.reset:Usable(count > 0 or not owned)
  part.apply:Words(count > 0 and BN.Speak("Put it on for %s", (string.gsub(string.gsub(BN.Money(cost), "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))) or "Put the looks on")
  part.apply:Usable(count > 0 and BN.CanPay(cost))
  part.cost:SetText(count == 0 and (not owned and UI.EMBER .. BN.Tongue("You don't have the looks that you try on. Look at them, but they can't be put on yet.") .. "|r" or UI.GREY .. BN.Tongue(
    "Click a look to try it on. Trying is free, you only pay when you put it on.") .. "|r") or BN.Speak("%s would change.", BN.Tongue(BN.Plural(count, "place"))) .. (not owned and " " .. UI.EMBER .. BN.Tongue("The looks that you don't have stay off.") ..
    "|r" or "") .. (BN.CanPay(cost) and "" or " " .. UI.EMBER .. BN.Tongue("You don't have enough gold for it.") .. "|r"))
  Dress()
  BN.HeadLine(#list > 0 and BN.Speak("%d shown", #list) or "")
end

-- "looks", "sets" or "mine", for the walkthrough
function BN.LooksView(name)
  view = name
  BN.Changed()
end

page.parts = function()
  local buttons = part.views and part.views.buttons or {}

  return setmetatable({ pays = part.apply and (part.apply:IsShown() and { part.reset, part.apply } or part.box), sets = part.outfits and (part.outfits:IsShown() and { part.outfits, part.save } or part.box), whole = buttons[2], own = buttons[3] }, { __index = part })
end

BN.Page(page)

for _, event in ipairs({ "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY" }) do
  BN.On(event, function()
    if BN.PageOpen("moomog") then
      BN.Changed()
    end
  end)
end
