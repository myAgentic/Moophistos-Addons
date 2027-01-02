-- The floor of the Cowsino: a window on it that follows you around. A click walks you there, a click on a table goes there and opens the game, and the mouse wheel zooms. Everybody else who's in here walks
-- around, too, says things and pulls faces. Where they are comes from Guests.lua, and how they look from Doll.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Doll, Emote, Floor, Guests, Tokens, Wardrobe = BN.UI, BN.Casino, BN.Doll, BN.Emote, BN.Floor, BN.Guests, BN.Tokens, BN.Wardrobe
local abs, floor, max, min, random = math.abs, math.floor, math.max, math.min, math.random

local WIDE, HIGH = 732, 440             -- the window. It's wider while the chat is folded, see Wide
local BASE = 70                         -- pixels for one unit
local LEAST, MOST, NORMAL = 0.38, 1.8, 0.85     -- how small and how big it can be: with the smallest one sees all of it
local PIECE = 11                        -- so wide is one picture of the ground, the last one is narrower
local SE = Doll.SE
local LEVELS = 96                       -- so many frame levels are there for all who overlap
local ROOT = BN.ART .. "Floor\\"
local TALL = 1.75 * Doll.CE             -- how high somebody is on the picture
local BUBBLE, READ, STAY = 156, 120, 4.5        -- how wide what somebody says can be, how many letters of it, and how long it stays at least
local ARRIVE = 0.35                     -- seconds until a game opens when you've come to its table

-- what stands on the floor -> the place that a click on it leads to
local LEADS = { roulette = "roulette", blackjack = "blackjack", craps = "craps", poker = "poker", slots = "slots", bar = "bar", stool = "bar", closet = "shop", mirror = "wardrobe", podium = "podium", desk = "desk", jukebox = "jukebox", portal = "portal" }
-- the place -> the tab that opens there
local OPENS = { roulette = "roulette", blackjack = "blackjack", craps = "craps", poker = "poker", slots = "slots", shop = "shop", wardrobe = "wardrobe", podium = "riches", desk = "tab" }
local SIGNS = {
  roulette = { "Roulette", "A click walks you to the table and opens it." }, blackjack = { "Blackjack", "A click walks you to the table and opens it." }, craps = { "Craps", "A click walks you to the table and opens it." }, poker = { "Poker", "A click walks you to the table and opens it." },
  slots = { "Slots", "A click walks you to this one and opens it." }, bar = { "Moo Bar", "Milk, fresh from the owner. On the house." }, shop = { "Moodiste's shop", "Hats, capes, necklaces and little pets for cowpies. Trying on costs nothing." }, wardrobe = { "Wardrobe", "Who do you want to be, and what do you wear?" },
  podium = { "The best three", "Who has won the most at the tables, all losses taken off. A click shows the whole list." },
  desk = { "Moophisto's desk", "Ask him for cowpies, pay back what you owe, and see who owes the most." }, jukebox = { "Jukebox", "Music on, or off again." }, portal = { "To the dungeons", "Closes the Cowsino. Moovelong goes on by itself, and without it the dungeon finder opens." },
}

-- Who works here: the place, a name, what they wear, and what they say now and then
local KEEPERS = {
  { "roulette", "Clover", { race = "Draenei", skin = 1, hair = "Bun", tone = 5, hat = "Dealer's visor", top = "Waistcoat", legs = "Suit trousers" }, "Place your bets!", "The wheel is hungry." },
  { "blackjack", "Buttercup", { race = "Goblin", skin = 1, hair = 0, hat = "Dealer's visor", top = "Tuxedo", legs = "Suit trousers" }, "Twenty-one or bust!", "The house always stands at 17." },
  { "poker", "Sirloin", { race = "Undead", skin = 1, hair = 0, hat = "Top hat", top = "Waistcoat", legs = "Suit trousers" }, "Shuffle up and deal!", "Take a seat, if you dare." },
  -- he throws the dice himself
  { "craps", "Moophisto", { race = "Tauren", skin = 4, hat = "Dealer's visor", top = "Cow tabard", neck = "Gold chain" }, "Come on, seven!", "These dice are honest. I raised them myself." },
  { "bar", "Buttermilk", { race = "Pandaren", skin = 1, hat = "Chef hat", top = "Dungarees" }, "Fresh milk!", "Shaken, not churned." },
  { "shop", "Moodiste", { race = "Gnome", skin = 1, hair = "Pigtails", tone = 8, face = "Round glasses", top = "Winter sweater", legs = "Kilt" }, "Darling, that hide needs a hat!", "Horns are in this year." },
  { "desk", "Moolah", { race = "Tauren", skin = 6, hat = "Dealer's visor", top = "Cow tabard" }, "Moophisto never forgets a debt.", "Out of cowpies? Fill in this form." },
}

-- what's written above a thing: the words, and how far above its foot, in units
local BOARDS = { closet = { "Shop", 2.32 } }

local part = { things = {}, boards = {}, winners = {} }
local people = {}                       -- everybody who's drawn: { kind, name, walker, doll, shadow, tag, bubble, base }
local by = {}                           -- name -> one of them, the guests and you
local zoom, camx, camy, pan = nil, nil, nil, nil
local hover, pressed, rankAt, goAt, goes = nil, nil, 0, nil, nil
local me

-- Where things are on the floor, in pixels from its upper left corner
local function Spot(x, z)
  return x * BASE, (Floor.TOP + z * SE) * BASE
end

-- and the other way around
local function Ground(px, py)
  return px / BASE, (py / BASE - Floor.TOP) / SE
end

-- the pointer on the floor, in its pixels
local function Pointer()
  local x, y = GetCursorPosition()
  local scale = part.world:GetEffectiveScale()
  local left, top = part.world:GetLeft(), part.world:GetTop()

  if not left then
    return nil
  end

  return x / scale - left, top - y / scale
end

-- what those who work at a place wear
function Casino.Keeper(place)
  for _, keeper in ipairs(KEEPERS) do
    if keeper[1] == place then
      return Wardrobe.Write(Wardrobe.Named(keeper[3]))
    end
  end
end

-- Somebody new

local function Tag(one)
  local tag = CreateFrame("Frame", nil, part.over)

  tag:SetWidth(150)
  tag:SetHeight(14)
  -- the boards and the carpets have all kinds of colors, and on this one can read it everywhere
  tag.back = MooSkin.Fill(UI.Soft(tag), "ground", 0.66)
  tag.name = UI.Line(tag, "GameFontNormalSmall", 0, 0, 150, "CENTER")
  tag.title = UI.Line(tag, "GameFontHighlightSmall", 0, -12, 150, "CENTER")
  MooSkin.Ink(tag.title, "soft")

  for index, words in ipairs({ tag.name, tag.title }) do
    words:ClearAllPoints()
    words:SetPoint("TOP", 0, index == 1 and -1 or -13)
  end

  tag:Hide()

  -- a sleeping screen above the head of somebody who has closed the window
  one.away = part.over:CreateTexture(nil, "OVERLAY")
  one.away:SetTexture(BN.ART .. "Away")
  one.away:Hide()

  return tag
end

local function Bubble()
  local bubble = CreateFrame("Frame", nil, part.over)

  UI.Fill(bubble, 0.98, 0.96, 0.9, 0.96)
  UI.Edge(bubble, 1, { 0.1, 0.06, 0.08 })
  bubble.text = UI.Label(bubble, "GameFontHighlightSmall", 7, -5, BUBBLE - 14, "CENTER")
  bubble.text:SetTextColor(0.12, 0.08, 0.1)
  bubble.text:SetShadowColor(0, 0, 0, 0)
  bubble.tip = bubble:CreateTexture(nil, "ARTWORK")
  bubble.tip:SetTexture(0.98, 0.96, 0.9, 0.96)
  bubble.tip:SetPoint("TOP", bubble, "BOTTOM", 0, 1)
  bubble.tip:SetWidth(5)
  bubble.tip:SetHeight(5)
  bubble:Hide()

  return bubble
end

local spare = {}                        -- figures that nobody needs right now

-- The little one of somebody. It walks a bit behind him and catches up when he stands still. seconds: since the last picture, nil: it's put there at once
local function Follow(one, seconds)
  local pet, x, z, way = one.pet, one.walker:Where()
  local side = math.pi * 2 * way / Doll.SIDES
  -- behind his right heel: he looks along sin and cos of his side
  local tx, tz = x + math.cos(side) * 0.42 + math.sin(side) * 0.3, z + math.sin(side) * 0.16 + math.cos(side) * 0.36

  tz = max(tz, z + 0.05)

  if not pet.px or not seconds or abs(pet.px - x) + abs(pet.pz - z) > 4 then
    pet.px, pet.pz = tx, tz
  end

  local dx, dz = tx - pet.px, tz - pet.pz
  local long = math.sqrt(dx * dx + dz * dz)
  local walks = long > (pet.walks and 0.05 or 0.3)

  if walks then
    local by_ = min(long, (seconds or 0) * min(4, 1.4 + long * 1.6))

    pet.px, pet.pz = pet.px + dx / long * by_, pet.pz + dz / long * by_
    pet:Face(Floor.Way(dx, dz))
  elseif pet.walks then
    pet:Face(way)
  end

  if walks ~= pet.walks then
    pet.walks = walks
    pet:Do(walks and "walk" or "idle")
  end

  local px, py = Spot(pet.px, pet.pz)

  pet:At(px, -py)
end

-- everybody who has bought one gets his own, and whoever has put it away none
local function Dress(one, look)
  one.doll:Wear(look)

  local pet, kind = Doll.Pet(one.pet, Wardrobe.Write(look), part.world, 0, 0, BASE)

  one.pet, one.haspet = pet, kind ~= nil

  if pet and kind then
    pet.z = -1
    Follow(one)
    UI.Show(pet, one.seen)
  end
end

local function Add(kind, name, letters, walker)
  local one = table.remove(spare) or {}

  one.kind, one.name, one.walker, one.letters = kind, name, walker, letters
  one.doll = one.doll or UI.Doll(part.world, 0, 0, BASE)
  one.shadow = one.shadow or part.world:CreateTexture(nil, "BORDER")
  one.shadow:SetTexture(ROOT .. "shadow")
  one.shadow:SetWidth(0.86 * BASE)
  one.shadow:SetHeight(0.42 * BASE)
  one.tag, one.bubble = one.tag or Tag(one), one.bubble or Bubble()
  one.walks, one.base, one.does, one.till, one.seen, one.lift = nil, nil, nil, 0, nil, nil
  one.doll:Letters(letters)
  one.doll.letters = nil
  Dress(one, Wardrobe.Read(letters))
  one.doll:Feel(nil)
  one.doll:Do("idle")
  one.doll:Face(walker.way, true)
  people[#people + 1] = one

  if kind == "me" or kind == "guest" then
    by[name] = one
  end

  rankAt = 0

  return one
end

local function Remove(name)
  local one = by[name]

  by[name] = nil

  for index, other in ipairs(people) do
    if other == one then
      table.remove(people, index)
      one.doll:Hide()
      one.shadow:Hide()
      one.haspet = nil

      if one.pet then
        one.pet:Hide()
      end

      one.tag:Hide()
      one.away:Hide()
      one.bubble:Hide()
      spare[#spare + 1] = one
      break
    end
  end
end

local function Named(one)
  local title = (one.kind == "me" or one.kind == "guest") and Tokens.Of(one.name)

  if one.kind == "winner" then
    title = BN.Number(one.value)
  end

  BN.Verbatim(one.tag.name, one.name)

  if one.kind == "keeper" or one.kind == "cow" then
    MooSkin.Ink(one.tag.name, "soft")
  elseif one.kind == "me" or one.kind == "winner" then
    MooSkin.Ink(one.tag.name, "goldink")
  else
    MooSkin.Ink(one.tag.name, "ink")
  end

  one.tag.title:SetText(title or "")
  one.tag:SetWidth(min(150, max(one.tag.name:GetStringWidth(), title and one.tag.title:GetStringWidth() or 0) + 12))
  one.tag:SetHeight(title and 27 or 15)
  one.tag.back:Bend(title and 20 or 15)
end

-- What somebody says. own: a line of the house, in your language
local function Says(one, text, own)
  local bubble = one.bubble

  text = string.gsub(string.gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", "")
  text = string.gsub(text, "|H.-|h(.-)|h", "%1")

  if #text > READ then
    text = string.gsub(string.sub(text, 1, READ), "[\192-\255][\128-\191]*$", "") .. "..."
  end

  if own then
    bubble.text:SetText(text)
  else
    BN.Verbatim(bubble.text, BN.Emojis and BN.opt.emojis and BN.Emojis.Dress(text) or text)
  end

  bubble.text:SetWidth(BUBBLE - 14)

  local wide = min(BUBBLE, max(26, bubble.text:GetStringWidth() + 16))

  bubble.text:SetWidth(wide - 14)
  bubble:SetWidth(wide)
  bubble:SetHeight(max(20, bubble.text:GetHeight() + 10))
  one.till = GetTime() + STAY + #text * 0.05
end

-- Who's here: the guests that others have told of, those who work here, four cows that are always around, and two of the wild cards
local function Fill()
  for _, keeper in ipairs(KEEPERS) do
    local at = Floor.PLACES[keeper[1]].keeper
    local one = Add("keeper", keeper[2], Wardrobe.Write(Wardrobe.Named(keeper[3])), Floor.Walker(at[1], at[2], at[3]))

    one.place, one.lines, one.nextAt = keeper[1], { keeper[4], keeper[5] }, GetTime() + 5 + random() * 40
    one.rest = "hold"
    Named(one)
  end

  local cows, wild = { unpack(BN.Poker.COWS) }, BN.Poker.WILD
  local first = random(#wild)

  cows[#cows + 1], cows[#cows + 2] = wild[first], wild[(first + random(#wild - 1) - 1) % #wild + 1]

  for index, cow in ipairs(cows) do
    local start = ({ { 8.4, 12.2 }, { 11.2, 6 }, { 5.6, 3.6 }, { 12.6, 11 }, { 15.4, 12.6 }, { 3.6, 11.4 } })[index] or { 11, 9 }
    local one = Add("cow", cow.name, cow.letters, Floor.Walker(start[1], start[2], random(0, 63)))

    one.nextAt, one.seat, one.mad = GetTime() + 2 + random() * 14, index < 5 and index + 2 or nil, cow.mad
    Named(one)
  end
end

-- The three who have won the most stand on the podium, also when they aren't here
local function Winners()
  local top = BN.Riches.Top()

  for index = 1, 3 do
    local one, old = top[index], part.winners[index]
    local mark = one and one.mark .. one.looks .. one.value or nil

    if mark ~= (old and old.mark) then
      if old then
        for at, other in ipairs(people) do
          if other == old then
            table.remove(people, at)
          end
        end

        old.doll:Hide()
        old.shadow:Hide()
        old.tag:Hide()
        old.away:Hide()
        old.haspet = nil

        if old.pet then
          old.pet:Hide()
        end

        spare[#spare + 1] = old
        part.winners[index] = nil
      end

      if one then
        local step, at = BN.Riches.STEPS[index], part.podium
        local new = Add("winner", one.name, one.looks, Floor.Walker(at[1] + step[1], at[2] + 0.03, 32))

        new.mark, new.value, new.lift, new.rest, new.place = mark, one.value, step[2] * Doll.CE, index == 1 and "cheer" or index == 2 and "wave" or "clap", "podium"
        new.doll:Always(index == 1 and "win" or "good")
        part.winners[index] = new
        Named(new)
      end
    end
  end
end

local function Taken(place, spot)
  for _, one in ipairs(people) do
    if one ~= me and one.walker.place == place and one.walker.spot == spot then
      return true
    end
  end

  return false
end

-- the cows stroll around by chance, and at your poker table they sit down
local function Stroll(one, now)
  if now < one.nextAt then
    return
  end

  one.nextAt = now + 7 + random() * 16

  if one.mad then
    -- they never stand still for long
    one.nextAt = now + 2 + random() * 6
  end

  if not one.seat then
    -- there's no chair left for the wild cards out here
  elseif BN.Poker.Where() and one.walker.place ~= "poker" then
    local spot = Floor.PLACES.poker[one.seat]

    one.walker:Go(spot[1], spot[2], spot[3])
    one.walker.place, one.walker.spot = "poker", one.seat
    return
  elseif BN.Poker.Where() then
    return
  end

  local dice = random()

  if one.mad and dice < 0.6 then
    Emote.Do(one.doll, ({ "dance", "rage", "laugh", "cry", "flex", "cheer", "sleep", "moo" })[random(8)])
    return
  elseif dice < 0.45 then
    local place = ({ "roulette", "blackjack", "craps", "slots", "bar", "bar", "shop", "podium" })[random(8)]
    local number, spot = Floor.Spot(place, Taken, random() * Floor.WIDE, random() * Floor.DEEP)

    one.walker:Go(spot[1], spot[2], spot[3])
    one.walker.place, one.walker.spot = place, number
  elseif dice < 0.7 then
    one.walker:Go(Floor.DANCE[1] + (random() - 0.5) * 4, Floor.DANCE[2] + (random() - 0.5) * 2.4)
  elseif dice < 0.9 then
    one.walker:Go(1 + random() * (Floor.WIDE - 2), 3 + random() * 12)
  else
    Emote.Do(one.doll, ({ "wave", "laugh", "flex", "think", "clap" })[random(5)])
  end
end

-- those of the house who are at a place right now: { name, letters }
function Casino.House(place)
  local at = {}

  for _, one in ipairs(people) do
    if one.kind == "cow" and one.walker.place == place and not one.walker:Moves() then
      table.insert(at, 1, { name = one.name, letters = one.letters })
    -- when the real Moophisto sits at his own table he isn't in the row twice
    elseif one.kind == "keeper" and one.place == place and one.name ~= BN.name and not Guests.Get(one.name) then
      at[#at + 1] = { name = one.name, letters = one.letters }
    end
  end

  return at
end

-- Moving

-- You walk to a place on the floor
local function Walk(x, z)
  me.walker:Go(x, z)

  local points = me.walker.points

  if points then
    x, z = points[#points - 1], points[#points]
  end

  goes = nil
  Guests.Walk(x, z)
end

-- Your place is at one of the tables now. walk: you go there, and what's there opens when you arrive.
local function To(place, walk, x, z)
  local walker = me and me.walker or Floor.Me()

  if walker.place == place and not walk then
    return
  end

  local mx, mz = walker:Where()
  local number, spot = Floor.Spot(place, Taken, x or mx, z or mz)

  walker:Go(spot[1], spot[2], spot[3])
  walker.place, walker.spot = place, number
  goes, goAt = walk and place or nil, nil
  Guests.Walk(spot[1], spot[2], place, number)
end

-- a tab has been opened with a click on it, so that's where you are
function Casino.Stand(place)
  if Floor.PLACES[place] then
    To(place)
  end
end

local music = false

local function Arrived(place)
  goes = nil

  if OPENS[place] then
    Casino.Go(OPENS[place])
  elseif place == "portal" then
    Casino.Leave()
  elseif place == "bar" then
    for _, one in ipairs(people) do
      if one.kind == "keeper" and one.place == "bar" then
        Says(one, "One milk, coming up!", true)
        Emote.Do(one.doll, "wave")
      end
    end

    Casino.Drink()
  elseif place == "jukebox" then
    music = not music

    if music then
      PlayMusic("Sound\\Music\\ZoneMusic\\DMF_L70ETC01.mp3")
      Emote.Do(me.doll, "dance")
      Guests.Emote("dance")
    else
      StopMusic()
    end
  end
end

-- a mug of milk in the hand for a while. It isn't bought, so it's only on your figure and not in the wardrobe.
local milk = 0

function Casino.Drink()
  milk = GetTime() + 180

  if me then
    Dress(me, Casino.Looks())
    Emote.Do(me.doll, "cheer")
  end
end

-- what your figure wears right now
function Casino.Looks()
  local look = Wardrobe.Mine()

  if GetTime() < milk then
    for index, one in ipairs(BN.Dolls.WARDROBE.hand) do
      if one.name == "Milk bottle" then
        look.hand = index
      end
    end
  end

  return look
end

-- An emote of yours, by its name
function Casino.Emote(which)
  if me and part.world:IsVisible() then
    Emote.Do(me.doll, which)
    me.does = Emote.LIST[which][4] and nil or which

    if Emote.LIST[which][5] then
      Says(me, Emote.LIST[which][5], true)
    end
  end

  Guests.Emote(which)
end

-- The camera

local function Show()
  local wide, high = Floor.WIDE * BASE * zoom, Floor.HIGH * BASE * zoom
  local x = wide <= WIDE and (WIDE - wide) / 2 or min(0, max(WIDE - wide, WIDE / 2 - camx * zoom))
  local y = high <= HIGH and (HIGH - high) / 2 or min(0, max(HIGH - high, HIGH / 2 - camy * zoom))

  part.left, part.top = x, y
  part.world:SetPoint("TOPLEFT", part.child, "TOPLEFT", x / zoom, -y / zoom)
end

local function Zoom(to)
  to = max(LEAST, min(MOST, to))

  if zoom ~= to then
    zoom, BN.opt.cowszoom = to, to
    part.world:SetScale(zoom)
    Show()
  end
end

-- Whoever stands farther in front lies above those behind him, but only those who overlap need levels of their own
local list, rects = {}, {}

local function Behind(a, b)
  return a.z < b.z
end

local function Rank()
  local count = 0

  for _, thing in ipairs(part.things) do
    count = count + 1
    list[count] = thing
  end

  for _, one in ipairs(people) do
    if one.seen then
      local px, py = Spot(one.x, one.z)

      count = count + 1
      py = py - (one.lift or 0) * BASE
      one.left, one.right, one.up, one.down = px - 0.72 * BASE, px + 0.72 * BASE, py - 2.15 * BASE, py + 0.2 * BASE
      one.span = #one.doll.sheets + 1
      list[count] = one

      local pet = one.haspet and one.pet

      if pet then
        local x, y = Spot(pet.px, pet.pz)

        count = count + 1
        y = y - (one.lift or 0) * BASE
        pet.little = pet.little or { small = true, doll = pet }
        pet.little.z, pet.little.x, pet.little.owner = pet.pz, pet.px, one
        pet.little.left, pet.little.right, pet.little.up, pet.little.down = x - 0.36 * BASE, x + 0.36 * BASE, y - BASE, y + 0.1 * BASE
        pet.little.span = #pet.sheets + 1
        list[count] = pet.little
      end
    end
  end

  for index = count + 1, #list do
    list[index] = nil
  end

  table.sort(list, Behind)

  for index = 1, count do
    local one, level = list[index], 1

    for other = 1, index - 1 do
      local two = list[other]

      if two.rank + two.span > level and two.left < one.right and two.right > one.left and two.up < one.down and two.down > one.up then
        level = two.rank + two.span
      end
    end

    one.rank = min(level, LEVELS - one.span)

    if one.doll then
      one.doll:Level(part.level + one.rank)
    elseif one.frame.level ~= one.rank then
      one.frame.level = one.rank
      one.frame:SetFrameLevel(part.level + one.rank)
    end
  end
end

-- whoever or whatever is under the pointer, what's in front first
local function Under(px, py)
  for index = #list, 1, -1 do
    local one = list[index]

    if one.doll and not one.small then
      local x, y = Spot(one.x, one.z)

      y = y - (one.lift or 0) * BASE

      if abs(px - x) < 0.36 * BASE and py < y + 4 and py > y - TALL * BASE then
        return one
      end
    elseif not one.doll and LEADS[one.name] and px > one.left and px < one.right and py > one.up and py < one.down then
      return one
    end
  end
end

local function Tips(one)
  if one == hover then
    return
  end

  if hover and hover.glow then
    hover.glow:Hide()
  end

  hover = one

  if not one then
    GameTooltip:Hide()
    return
  end

  GameTooltip:SetOwner(part.child, "ANCHOR_CURSOR")

  if one.doll then
    GameTooltip:SetText(one.name, 1, 0.82, 0.4)

    local title = (one.kind == "me" or one.kind == "guest") and Tokens.Of(one.name)

    if title then
      GameTooltip:AddLine(BN.Tongue(title), 0.98, 0.72, 0.86)
    end

    if one.kind == "winner" then
      GameTooltip:AddLine(BN.Tongue(BN.Plural(one.value, "cowpie")), 0.98, 0.72, 0.86)
    end

    GameTooltip:AddLine(BN.Tongue(one.kind == "me" and "That's you." or one.kind == "winner" and "A click shows the whole list." or one.kind == "guest" and "Click: walk there. Right-click: whisper." or "Belongs to the house."), 0.8, 0.78, 0.74)
  else
    local sign = SIGNS[LEADS[one.name]]

    GameTooltip:SetText(BN.Tongue(sign[1]), 1, 0.82, 0.4)
    GameTooltip:AddLine(BN.Tongue(sign[2]), 0.8, 0.78, 0.74, true)
    one.glow:Show()
  end

  GameTooltip:Show()
end

local function Click(button)
  local px, py = Pointer()
  local one = px and Under(px, py)

  if not px or not me then
    return
  end

  if one and one.doll then
    if one == me then
      me.doll:Jump(2)
    elseif button == "RightButton" and one.kind == "guest" then
      Casino.Whisper(one.name)
    elseif one.kind == "winner" then
      To("podium", true, one.x, one.z + 1)
    else
      -- next to them, and face to face
      local side = select(1, me.walker:Where()) < one.x and -0.75 or 0.75

      Walk(one.x + side, one.z + 0.05)
      me.walker.goal = side < 0 and 48 or 16
    end
  elseif one then
    To(LEADS[one.name], true, one.at[1], one.at[2] + 0.9)
  elseif button ~= "RightButton" then
    local x, z = Ground(px, py)

    if z > 0.2 then
      Walk(x, z)
      part.ring.at = GetTime()
      part.ring:ClearAllPoints()
      part.ring:SetPoint("CENTER", part.world, "TOPLEFT", px, -py)
      part.ring:Show()
    end
  end
end

-- What they say, above their heads. Those who stand close together would cover each other's words, so whoever stands farther back gets his higher up.
local speakers = {}

local function Lower(a, b)
  return a.sayy > b.sayy
end

local function Bubbles()
  table.sort(speakers, Lower)

  for index, one in ipairs(speakers) do
    local wide, high = one.bubble:GetWidth(), one.bubble:GetHeight()
    local y, again = one.sayy, true

    while again do
      again = false

      for other = 1, index - 1 do
        local two = speakers[other]

        if abs(one.sayx - two.sayx) < (wide + two.bubble:GetWidth()) / 2 + 2 and y > two.sayy - two.bubble:GetHeight() - 3 and y - high < two.sayy + 3 then
          y, again = two.sayy - two.bubble:GetHeight() - 6, true
        end
      end
    end

    one.sayy = max(high + 4, y)
    one.bubble:SetPoint("BOTTOM", part.child, "TOPLEFT", one.sayx, -one.sayy)
  end
end

-- one picture of the game
local function Tick(_, seconds)
  local now = GetTime()

  if not me then
    return
  end

  for index = #speakers, 1, -1 do
    speakers[index] = nil
  end

  -- everybody moves
  local again = now > rankAt

  for _, one in ipairs(people) do
    if one.kind == "cow" then
      Stroll(one, now)
    elseif one.kind == "keeper" and now > one.nextAt then
      one.nextAt = now + 35 + random() * 70

      if one.seen then
        Says(one, one.lines[random(2)], true)
      end
    end

    local x, z, way, moves = one.walker:Where()
    local px, py = Spot(x, z)

    if moves ~= one.walks then
      one.walks = moves

      if moves then
        one.does = nil
        one.doll:Feel(nil)
        one.doll:Do("walk")
      else
        one.base = nil
      end
    end

    if not moves then
      local base = one.does or Floor.Dances(x, z) and "dance" or one.walker.place and "hold" or one.rest or "idle"

      if base ~= one.base then
        one.base = base

        if Emote.LIST[base] then
          Emote.Do(one.doll, base)
        else
          one.doll:Do(base)
        end
      end
    end

    if one.x ~= x or one.z ~= z then
      again = again or moves and now > rankAt - 0.15
      one.x, one.z = x, z
      one.doll:At(px, -py + (one.lift or 0) * BASE)
      one.shadow:SetPoint("CENTER", part.world, "TOPLEFT", px, -py)
    end

    if one.haspet and one.seen then
      if one.kind ~= "winner" then
        Follow(one, seconds)
      elseif one.pet.lifted ~= one then
        one.pet.lifted, one.pet.px, one.pet.pz = one, x + 0.3, z + 0.02
        one.pet:At(px + 0.3 * BASE, -py - 3 + one.lift * BASE)
      end
    end

    if one.doll.goal ~= way then
      one.doll:Face(way)
    end

    -- those who are out of sight cost nothing
    local vx, vy = part.left and px * zoom + part.left or 0, part.top and py * zoom + part.top or 0
    local seen = vx > -80 * zoom and vx < WIDE + 80 * zoom and vy > -10 and vy < HIGH + 170 * zoom

    if seen ~= one.seen then
      one.seen, again = seen, true
      UI.Show(one.doll, seen)
      UI.Show(one.shadow, seen and not one.lift)

      if one.pet then
        UI.Show(one.pet, seen and one.haspet)
      end
    end

    -- the name below the feet, and what they say above the head
    local named = seen and (one == hover or one == me or zoom >= 0.7 and one.kind ~= "keeper" and one.kind ~= "winner")

    UI.Show(one.tag, named)

    if named then
      one.tag:SetPoint("TOP", part.child, "TOPLEFT", vx, -vy - 5 * zoom)
    end

    local away = seen and one.kind == "guest" and Guests.Get(one.name)

    away = away and away.away

    UI.Show(one.away, away)

    if away then
      local size = max(16, 24 * zoom)

      one.away:SetWidth(size)
      one.away:SetHeight(size)
      one.away:SetPoint("BOTTOM", part.child, "TOPLEFT", vx, -vy + (TALL * BASE + (one.lift or 0) * BASE + 4 + math.sin(now * 2) * 1.5) * zoom)
    end

    local speaks = seen and now < one.till

    UI.Show(one.bubble, speaks)

    if speaks then
      one.sayx, one.sayy = max(BUBBLE / 2 + 2, min(WIDE - BUBBLE / 2 - 2, vx)), vy - (TALL * BASE + (one.lift or 0) * BASE + 8) * zoom
      speakers[#speakers + 1] = one
    end
  end

  Bubbles()

  if again then
    rankAt = now + 0.5
    Rank()
  end

  -- you've arrived where something is
  if goes and not me.walker:Moves() then
    goAt = goAt or now + ARRIVE

    if now >= goAt then
      goAt = nil
      Arrived(goes)
    end
  end

  if milk > 0 and now > milk then
    milk = 0
    Dress(me, Casino.Looks())
  end

  -- the camera follows you, unless you're looking around
  local x, y = Spot(me.x or 11, me.z or 14)

  y = y - 0.7 * BASE

  if pan then
    if pan.held then
      local cx, cy = GetCursorPosition()
      local scale = part.child:GetEffectiveScale() * zoom

      camx, camy = pan.x - (cx - pan.cx) / scale, pan.y + (cy - pan.cy) / scale
      pan.at = now
    elseif me.walks or now - pan.at > 6 then
      pan = nil
    end
  else
    local by_ = min(1, seconds * 5)

    camx, camy = camx + (x - camx) * by_, camy + (y - camy) * by_
  end

  local half, tall = WIDE / 2 / zoom, HIGH / 2 / zoom

  camx, camy = max(half, min(Floor.WIDE * BASE - half, camx)), max(tall, min(Floor.HIGH * BASE - tall, camy))
  Show()

  -- where you've clicked
  if part.ring.at then
    local age = (now - part.ring.at) / 0.45

    if age >= 1 then
      part.ring.at = nil
      part.ring:Hide()
    else
      part.ring:SetAlpha(1 - age)
      part.ring:SetWidth((14 + 26 * age))
      part.ring:SetHeight((14 + 26 * age) * SE)
    end
  end

  if MouseIsOver(part.view) and not (pan and pan.held) and not UI.Asking() then
    local px, py = Pointer()

    Tips(px and Under(px, py) or nil)
  elseif hover then
    Tips(nil)
  end
end

local function Build(frame)
  -- the room has its own light, whatever the look is
  local view = MooSkin.Night(CreateFrame("ScrollFrame", nil, frame))
  local child = CreateFrame("Frame", nil, view)
  local world = CreateFrame("Frame", nil, child)

  view:SetPoint("TOPLEFT", 0, 0)
  view:SetWidth(WIDE)
  view:SetHeight(HIGH)
  child:SetWidth(WIDE)
  child:SetHeight(HIGH)
  view:SetScrollChild(child)
  UI.Fill(child, 0.12, 0.07, 0.04, 1)
  world:SetWidth(Floor.WIDE * BASE)
  world:SetHeight(Floor.HIGH * BASE)
  part.view, part.child, part.world, part.level = view, child, world, world:GetFrameLevel()

  for index = 1, math.ceil(Floor.WIDE / PIECE) do
    local art = world:CreateTexture(nil, "BACKGROUND")
    local left = (index - 1) * PIECE

    art:SetTexture(ROOT .. "ground" .. index)
    art:SetPoint("TOPLEFT", left * BASE, 0)
    art:SetWidth(min(PIECE, Floor.WIDE - left) * BASE)
    art:SetHeight(Floor.HIGH * BASE)
  end

  part.ring = UI.Art(world, "Ring", 0, 0, 20, 12, "ARTWORK")
  part.ring:SetVertexColor(1, 0.85, 0.4)
  part.ring:Hide()

  for _, stand in ipairs(Floor.STANDS) do
    local at, px, py = Floor.THINGS[stand[1]], Spot(stand[2], stand[3])
    local thing = CreateFrame("Frame", nil, world)
    local art, glow = thing:CreateTexture(nil, "ARTWORK"), thing:CreateTexture(nil, "OVERLAY")

    thing:SetPoint("TOPLEFT", px + at[7] * BASE, -(py - at[8] * BASE))
    thing:SetWidth(at[5] * BASE)
    thing:SetHeight(at[6] * BASE)

    for _, picture in ipairs({ art, glow }) do
      picture:SetAllPoints()
      picture:SetTexture(ROOT .. "things")
      picture:SetTexCoord(at[1], at[2], at[3], at[4])
    end

    glow:SetBlendMode("ADD")
    glow:SetAlpha(0.32)
    glow:Hide()
    local board = BOARDS[stand[1]]

    if board then
      local words = MooSize.Text(thing, "GameFontNormalLarge")

      words:SetPoint("CENTER", world, "TOPLEFT", px, -(py - board[2] * BASE * Doll.CE))
      words:SetText(BN.Tongue(board[1]))
      words:SetTextColor(1, 0.86, 0.42)
      words:SetShadowColor(0, 0, 0, 1)
      words:SetShadowOffset(1.5, -1.5)
      part.boards[#part.boards + 1] = { words, board[1] }
    end

    if stand[1] == "podium" then
      part.podium = { stand[2], stand[3] }
    end

    part.things[#part.things + 1] = { frame = thing, glow = glow, name = stand[1], at = { stand[2], stand[3] }, z = stand[3], span = 1, left = px + at[7] * BASE, right = px + (at[7] + at[5]) * BASE, up = py - at[8] * BASE, down = py + (at[6] - at[8]) * BASE }
  end

  part.over = CreateFrame("Frame", nil, child)
  part.over:SetAllPoints()
  part.over:SetFrameLevel(part.level + LEVELS + 2)

  child:EnableMouse(true)
  child:EnableMouseWheel(true)
  child:SetScript("OnMouseWheel", function(_, way) Zoom(zoom * (way > 0 and 1.15 or 1 / 1.15)) end)
  child:SetScript("OnMouseDown", function(_, button)
    local x, y = GetCursorPosition()

    pressed = { x = x, y = y, button = button }

    if button == "RightButton" then
      pan = { held = true, cx = x, cy = y, x = camx, y = camy, at = GetTime() }
    end
  end)
  child:SetScript("OnMouseUp", function(_, button)
    local x, y = GetCursorPosition()
    local still = pressed and abs(x - pressed.x) + abs(y - pressed.y) < 8

    if pan then
      pan.held = nil
      pan = not still and pan or nil
    end

    pressed = nil

    if still then
      BN.Safe(Click, button)
    end
  end)
  child:SetScript("OnUpdate", function(self, seconds) BN.Safe(Tick, self, seconds) end)
  child:SetScript("OnHide", function() Tips(nil) end)

  -- closer and farther away
  local plus = UI.Button(part.over, "+", WIDE - 30, -8, 22, function() Zoom(zoom * 1.25) end, "plain", 22)
  local minus = UI.Button(part.over, "-", WIDE - 30, -33, 22, function() Zoom(zoom / 1.25) end, "plain", 22)

  UI.Tip(plus, "Closer", "The mouse wheel does it, too. Hold the right mouse button and pull to look around.")
  UI.Tip(minus, "Farther away", "The mouse wheel does it, too.")
  -- what somebody says doesn't cover them
  plus:SetFrameLevel(part.over:GetFrameLevel() + 6)
  minus:SetFrameLevel(part.over:GetFrameLevel() + 6)
  part.plus, part.minus = plus, minus
  -- a click on it shows them all
  part.shade = CreateFrame("Button", nil, part.over)
  part.who = part.shade
  MooSkin.Fill(UI.Soft(part.shade, nil, 6), "ground", 0.8)
  part.shade:ClearAllPoints()
  part.shade:SetPoint("TOPLEFT", 8, -8)
  part.shade:SetHeight(22)
  part.count = UI.Line(part.shade, "GameFontHighlightSmall", 10, -5, WIDE - 70)
  part.who:SetScript("OnClick", function() Casino.WhosHere(true) end)
  UI.Tip(part.who, "Who's here", "A click shows the list of everybody who's in the Cowsino right now, and what they're at.")
  part.emotes = {}

  local ORDER = { "wave", "cheer", "dance", "laugh", "clap", "flex", "love", "cry", "rage", "sit", "sleep", "moo" }

  for index, which in ipairs(ORDER) do
    part.emotes[index] = UI.Button(frame, Emote.LIST[which][1], (index - 1) * 61, -HIGH - 6, 59, function() Casino.Emote(which) end, "quiet", 24)
    part.emotes[which] = part.emotes[index]
  end

  zoom = max(LEAST, min(MOST, tonumber(BN.opt.cowszoom) or NORMAL))
  world:SetScale(zoom)

  -- you, and all the others
  me = Add("me", BN.name, Wardrobe.Of(BN.name), Floor.Me())
  Named(me)
  Fill()
  Winners()

  for name, guest in pairs(Guests.All()) do
    Named(Add("guest", name, guest.letters, guest.walker))
  end

  local x, y = Spot(me.walker:Where())

  camx, camy = x, y - 0.7 * BASE

  -- the first time you walk in through the door
  if not me.walker.place then
    Walk(10.6 + random() * 0.8, 11.4 + random() * 1.4)
    me.walker.goal = 32
  end
end

-- how wide the window is
local function Wide(wide)
  if wide == WIDE then
    return
  end

  WIDE = wide
  part.view:SetWidth(wide)
  part.child:SetWidth(wide)
  part.plus:SetPoint("TOPLEFT", wide - 30, -8)
  part.minus:SetPoint("TOPLEFT", wide - 30, -33)

  local each = (wide + 2) / #part.emotes

  for index, button in ipairs(part.emotes) do
    button:Wide(each - 2, 24)
    button:SetPoint("TOPLEFT", (index - 1) * each, -HIGH - 6)
  end

  Show()
end

local function Refresh()
  Winners()

  for _, board in ipairs(part.boards) do
    board[1]:SetText(BN.Tongue(board[2]))
  end

  for _, one in ipairs(people) do
    if one.kind == "me" or one.kind == "guest" then
      Named(one)
    end
  end

  local others, trouble = Guests.Count(), Guests.Trouble()
  local away = 0

  for _, guest in pairs(Guests.All()) do
    away = away + (guest.away and 1 or 0)
  end

  part.count:SetText((trouble or others == 0 and "Nobody else is here right now" or others == 1 and BN.Tongue("One other player is here") or BN.Speak("%d other players are here", others)) ..
    (not trouble and away > 0 and ", " .. (away == others and others > 1 and BN.Tongue("all with a closed window") or away == 1 and BN.Tongue(others == 1 and "with a closed window" or "one with a closed window")
    or BN.Speak("%d with a closed window", away)) or ""))
  MooSkin.Ink(part.count, trouble and "warn" or "ink")
  part.shade:SetWidth(min(WIDE - 40, part.count:GetStringWidth() + 20))
end

-- What the others do

Guests.On("come", function(guest)
  if part.world and not by[guest.name] then
    local one = Add("guest", guest.name, guest.letters, guest.walker)

    Named(one)
    Emote.Do(one.doll, "wave")
  end

  Guests.Note("cowsino", BN.Speak("%s comes in", guest.name))
  BN.Changed()
end)

Guests.On("go", function(guest)
  if part.world and by[guest.name] then
    Remove(guest.name)
  end

  BN.Changed()
end)

Guests.On("look", function(guest)
  local one = by[guest.name]

  if one then
    if one.letters ~= guest.letters then
      Dress(one, Wardrobe.Read(guest.letters))
    end

    one.letters = guest.letters
    Named(one)
  end

  local level = Tokens.Level(guest.debt)

  if level > (guest.level or level) then
    Guests.Note("cowsino", BN.Speak("%s is a Moogenerate of level %d now: %s", guest.name, level, BN.Tongue(Tokens.Title(level))))
  end

  guest.level = level
end)

Guests.On("emote", function(guest, which)
  local one = by[guest.name]

  if one then
    one.does = Emote.LIST[which][4] and nil or which
    Emote.Do(one.doll, which)

    if Emote.LIST[which][5] then
      Says(one, Emote.LIST[which][5], true)
    end
  end
end)

Guests.On("mood", function(guest, which)
  local one = by[guest.name]

  if one then
    one.doll:Feel(which, 5)

    if which == "win" or which == "hot" then
      one.doll:Jump(2)
    end
  end
end)

Guests.On("chat", function(_, name, text)
  local one = name and by[name]

  if one then
    Says(one, text)
  end
end)

-- how you feel, here on the floor, too
function Casino.Mood(which, seconds)
  if me then
    me.doll:Feel(which, seconds)
  end
end

Casino.Views = Casino.Views or {}
Casino.Views.floor = { build = Build, refresh = Refresh, wide = Wide, busy = function() return false end,
  show = function()
    if me then
      Dress(me, Casino.Looks())
    end
  end,
  parts = function()
    return { floor = part.view, emotes = part.emotes and part.emotes[1], zoom = part.plus, dance = part.emotes and part.emotes.dance }
  end,
  -- for the tests
  world = function() return part, people, by, function() return zoom end end,
  click = Click, tick = Tick, to = To, walk = Walk }
