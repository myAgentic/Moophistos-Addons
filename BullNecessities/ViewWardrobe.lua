-- The wardrobe and the accessories shop of the Cowsino. Both have your figure on a little stage, and next to it everything that it can wear, tried on by itself in each tile. In the wardrobe there's what you are
-- and what you have. In the shop there's all the rest: a click tries a thing on, and it only costs cowpies when you buy it. Three things are cheaper every day, the same ones for everybody. Pull the figure with
-- the mouse, and it turns around.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Casino, Doll, Dolls, Wardrobe = BN.UI, BN.Casino, BN.Doll, BN.Dolls, BN.Wardrobe
local abs, floor, max, min = math.abs, math.floor, math.max, math.min

local STAGE, HIGH = 238, 476            -- the stage
local FEET, UNIT = -386, 138            -- where the figure stands, and how big it is
local PETX, PETY = 70, -8               -- its little one next to it
local LEFT, WIDE = 250, 482             -- and everything beside it
local COLUMNS, ROWS, TILE = 5, 4, 84
local ROOM = 54                         -- how high the picture in a tile is
local FOOT = 60

-- the kinds, in two rows: name, words
local KINDS = {
  wardrobe = { { "race", "Race" }, { "hair", "Hair" }, { "beard", "Beard" }, { "hat", "Hat" }, { "face", "Face" }, { "neck", "Neck" }, { "top", "Clothes" }, { "legs", "Trousers" }, { "back", "Back" }, { "hand", "Hand" }, { "pet", "Pet" }, { "aura", "Aura" } },
  shop = { { "offers", "Today's offers" }, { "hat", "Hats" }, { "face", "Faces" }, { "neck", "Necks" }, { "top", "Clothes" }, { "legs", "Trousers" }, { "back", "Backs" }, { "hand", "Hands" }, { "pet", "Pets" }, { "aura", "Auras" } },
}
-- what has the color for a kind
local COLOR = { race = "skin", hair = "tone", beard = "tone", top = "topcolor", legs = "legscolor", back = "backcolor", hand = "handcolor", neck = "neckcolor" }
-- what a tile shows of somebody: how big one unit is, from which height up, and from which side
local AIM = { race = { 47, 0.80, 32 }, hair = { 54, 0.78, 28 }, beard = { 66, 0.74, 30 }, hat = { 48, 0.84, 30 }, face = { 62, 0.82, 32 }, neck = { 82, 0.40, 31 }, top = { 74, 0.36, 30 }, legs = { 84, -0.06, 29 }, back = { 34, -0.02, 6 },
  hand = { 32, -0.1, 30 }, pet = { 34, -0.06, 29 }, aura = { 38, 0.86, 32 } }
-- the faces that it can pull, to look at them
local FACES = { "win", "loss", "hot", "bad", "allin", "bust", "good", "think", "laugh", "cry", "rage", "love", "wink", "sleep" }
local BOUGHT = 6                        -- so long she's happy about it

local wish                              -- the kind that the shop opens with

local function Thing(part, number)
  local list = part == "race" and Dolls.RACES or part == "hair" and Dolls.HAIRS or part == "beard" and Dolls.BEARDS or Dolls.WARDROBE[part]
  local one = list and list[number]

  return type(one) == "table" and one or nil, type(one) == "table" and (one.name or one[1]) or one
end

local function Make(which)
  local shop = which == "shop"
  local part = {}
  local kind = shop and "offers" or "race"
  local look                            -- what you wear
  local try                             -- { part, number }: what you've only tried on
  local shown                           -- the letters of what the figure wears right now
  local face, bought = 0, -99
  local pull                            -- { x, way, turned, at }: the figure is being turned

  local function Trying()
    return try and not Wardrobe.Has(try[1], try[2]) and try or nil
  end

  -- what the figure wears: yours, and what you try on
  local function Now()
    local now = {}

    for _, name in ipairs(Wardrobe.PARTS) do
      now[name] = look[name]
    end

    if Trying() then
      now[try[1]] = try[2]

      -- a color belongs to it, too
      local color = COLOR[try[1]]

      if color and (now[color] or 0) == 0 then
        now[color] = 1
      end
    end

    return now
  end

  -- quick: at once, and otherwise it turns around while it changes
  local function Dress(quick)
    local now = Now()
    local letters = Wardrobe.Write(now)

    if letters ~= shown then
      shown = letters

      local pet

      part.pet, pet = Doll.Pet(part.pet, letters, part.stage, STAGE / 2 + PETX, FEET + PETY, UNIT)
      part.figure:At(STAGE / 2 - (pet and 24 or 0), FEET)

      if part.pet and pet then
        part.pet:Face(part.figure.goal, true)
      end

      if quick then
        part.figure:Wear(now)
      else
        part.figure:Turn(function() part.figure:Wear(now) end, 1, 0.7)
      end
    end
  end

  local function Bare()
    return kind == "hair" and not Dolls.RACES[look.race].scalp or kind == "legs" and Dolls.RACES[look.race].legs ~= true
  end

  -- all tiles of this kind: { part, number, name }. In the wardrobe "nothing" comes first and the way to the shop last, in the shop the cheapest ones are first.
  local function Items()
    local list = {}

    if kind == "race" then
      for number, race in ipairs(Dolls.RACES) do
        list[number] = { part = kind, number = number, name = race.name }
      end

      return list
    elseif kind == "offers" then
      local _, offers = Wardrobe.Offers()

      local less = Wardrobe.Offers()
      local more, cowpies = {}, Casino.Chips()

      for index, one in ipairs(offers) do
        list[index] = { part = one[1], number = one[2], name = select(2, Thing(one[1], one[2])) }
      end

      -- and then the best things that you can pay right now
      for _, what in ipairs(Wardrobe.SOLD) do
        for number, one in ipairs(Dolls.WARDROBE[what]) do
          if one.price <= cowpies and not Wardrobe.Has(what, number) and not less[what .. number] then
            more[#more + 1] = { part = what, number = number, name = one.name, price = one.price }
          end
        end
      end

      table.sort(more, function(a, b) return a.price > b.price or a.price == b.price and a.name < b.name end)

      for index = 1, min(#more, COLUMNS * ROWS - #list) do
        list[#list + 1] = more[index]
      end

      return list
    elseif Bare() then
      return list
    elseif not shop then
      -- a shirt and trousers cost nothing, but somebody may like it better without
      list[1] = { part = kind, number = 0, name = kind == "hair" and "Bald" or "Nothing" }
    end

    for number in ipairs(kind == "hair" and Dolls.HAIRS or kind == "beard" and Dolls.BEARDS or Dolls.WARDROBE[kind]) do
      local _, full = Wardrobe.Price(kind, number)

      if shop and full > 0 or not shop and Wardrobe.Has(kind, number) then
        list[#list + 1] = { part = kind, number = number, name = select(2, Thing(kind, number)), price = full }
      end
    end

    if shop then
      table.sort(list, function(a, b) return a.price < b.price or a.price == b.price and a.number < b.number end)
    elseif Dolls.WARDROBE[kind] and Wardrobe.Count(kind) < select(2, Wardrobe.Count(kind)) then
      list[#list + 1] = { part = kind, number = -1, name = "More in the shop" }
    end

    return list
  end

  -- its own hair, if it has any
  local function Other(now, number)
    local race = Dolls.RACES[number]

    now.race = number
    now.skin = race.colors[now.skin] and now.skin or 1
    now.hair, now.tone = race.scalp and ((now.hair or 0) > 0 and now.hair or race.hair) or 0, race.scalp and (now.tone or 0) == 0 and race.tone or now.tone
  end

  -- puts something on that you have
  local function Wear(what, number)
    local color = COLOR[what]

    look[what] = number

    -- whatever has a color has one from the start
    if color and (look[color] or 0) == 0 then
      look[color] = 1
    end

    Wardrobe.Save(look)
  end

  local function Pick(item)
    if item.number == -1 then
      wish = kind
      Casino.Go("shop")

      return
    elseif item.number > 0 and not Wardrobe.Has(item.part, item.number) then
      -- the same one twice: not that, then
      try = not (try and try[1] == item.part and try[2] == item.number) and { item.part, item.number } or nil
      Casino.Sound("igMainMenuOptionCheckBoxOn")
    else
      try = nil

      if item.part == "race" then
        Other(look, item.number)
      end

      -- in the shop a click on what you wear already takes it off
      Wear(item.part, shop and look[item.part] == item.number and 0 or item.number)
    end

    Dress()
    BN.Changed()
  end

  -- the colors for what's chosen, and which part has them
  local function Colors()
    local of = shop and try and try[1] or shop and kind == "offers" and "" or kind
    local name = COLOR[of]

    if of == "race" then
      return Dolls.RACES[look.race].colors, name
    elseif Bare() then
      return {}, name
    elseif of == "hair" or of == "beard" then
      return Now()[of] > 0 and Dolls.TONES or {}, name
    end

    local one = name and Dolls.WARDROBE[of][Now()[of]]

    return one and one.color and Dolls.CLOTHS or {}, name
  end

  -- while it's being pulled
  local function Pulled()
    if not pull then
      return
    end

    local x = GetCursorPosition() / part.stage:GetEffectiveScale()
    local by = (x - pull.x) * 0.26

    pull.turned = pull.turned + abs(by - (pull.by or 0))
    pull.by = by
    part.figure:Face(pull.way + by, true)

    if part.pet then
      part.pet:Face(pull.way + by, true)
    end

    -- three times around within two seconds
    if GetTime() - pull.at > 2 then
      pull.turned, pull.at = 0, GetTime()
    elseif pull.turned > 3 * Doll.SIDES then
      pull.turned = 0
      part.figure:Feel("dizzy", 5)
    end
  end

  local function Turn(by)
    part.figure:Face(part.figure.goal + by)

    if part.pet then
      part.pet:Face(part.figure.goal)
    end
  end

  local function Stage(frame)
    -- the stage is lit by its own lamps, in both looks
    local stage = MooSkin.Night(CreateFrame("Frame", nil, frame))
    local art = stage:CreateTexture(nil, "BACKGROUND")

    stage:SetPoint("TOPLEFT", 0, 0)
    stage:SetWidth(STAGE)
    stage:SetHeight(HIGH)
    UI.Edge(stage, 0.5)
    art:SetAllPoints()
    art:SetTexture(BN.ART .. "Floor\\stage")
    part.stage = stage
    part.figure = UI.Doll(stage, STAGE / 2, FEET, UNIT)
    stage:EnableMouse(true)
    stage:SetScript("OnMouseDown", function()
      pull = { x = GetCursorPosition() / stage:GetEffectiveScale(), way = part.figure.way, turned = 0, at = GetTime() }
    end)
    stage:SetScript("OnMouseUp", function()
      -- a click makes it hop, and that's all it's good for
      if pull and pull.turned < 1.5 then
        part.figure:Jump(1)

        if part.pet then
          part.pet:Jump(2)
        end
      end

      pull = nil
    end)
    stage:SetScript("OnUpdate", Pulled)
    UI.Tip(stage, "This is you", "Pull it to turn it around, but not too fast. Others see you like this on the floor and at the tables.")

    part.over = CreateFrame("Frame", nil, stage)
    part.over:SetAllPoints()
    part.over:SetFrameLevel(stage:GetFrameLevel() + 60)
    part.turnleft = UI.Button(part.over, "<", 8, -HIGH + 32, 26, function() Turn(8) end, "plain", 24)
    part.turn = UI.Button(part.over, "Spin", 38, -HIGH + 32, 60, function() part.figure:Turn(nil, 3, 1.5) end, "plain", 24)
    part.faces = UI.Button(part.over, "Pull a face", 102, -HIGH + 32, 98, function()
      face = face % #FACES + 1
      part.figure:Feel(FACES[face], 4)
    end, "plain", 24)
    part.turnright = UI.Button(part.over, ">", 204, -HIGH + 32, 26, function() Turn(-8) end, "plain", 24)
    UI.Tip(part.faces, "Pull a face", "How it looks after a win, a loss, all in, a comeback, and when everything is gone.")
  end

  local function Dot(frame, index)
    -- it has to show the color as it is
    local dot = MooSkin.Keep(CreateFrame("Button", nil, frame))

    dot:SetPoint("TOPLEFT", LEFT + (index - 1) * 27, -52)
    dot:SetWidth(22)
    dot:SetHeight(16)
    dot.back = UI.Fill(dot, 1, 1, 1, 1)
    dot.edge = UI.Edge(dot, 0.35, { 0.5, 0.5, 0.52 })
    dot.on = dot:CreateTexture(nil, "OVERLAY")
    dot.on:SetTexture(0.945, 0.71, 0.2, 1)
    dot.on:SetPoint("BOTTOMLEFT", 0, -3)
    dot.on:SetWidth(22)
    dot.on:SetHeight(2)
    dot:SetScript("OnClick", function()
      local _, name = Colors()

      PlaySound("igMainMenuOptionCheckBoxOn")
      look[name] = index
      Wardrobe.Save(look)
      Dress(true)
      BN.Changed()
    end)

    return dot
  end

  local function Tile(tile)
    local wide = tile:GetWidth()

    tile.back = MooSkin.Fill(UI.Soft(tile, nil, 8, 0, 2, 2), "card")
    tile.doll = UI.Bust(tile, wide / 2, -ROOM - 3, 40, 0, wide - 8, ROOM)
    tile.doll.slow, tile.doll.calm = true, true
    tile.none = UI.Art(tile, "Cross", (wide - 22) / 2, -20, 22, 22)
    MooSkin.Fill(tile.none, "faint")
    tile.more = UI.Art(tile, "Cowpie", (wide - 40) / 2, -11, 40, 40)
    -- over the picture
    tile.front = CreateFrame("Frame", nil, tile)
    tile.front:SetAllPoints()
    tile.front:SetFrameLevel(tile:GetFrameLevel() + 24)
    tile.name = UI.Line(tile.front, "GameFontHighlightSmall", 3, -56, wide - 6, "CENTER")

    -- a golden line around the one that it wears, with the corners of the tile
    local mark = CreateFrame("Frame", nil, tile.front)

    mark:SetPoint("TOPLEFT", 2, -2)
    mark:SetPoint("BOTTOMRIGHT", -2, 2)
    mark.radius = 8
    tile.on = UI.Edge(mark, 1, { 0.945, 0.71, 0.2 })
    tile.price = UI.Line(tile.front, "GameFontHighlightSmall", 0, -68, wide / 2 + 12, "RIGHT")
    tile.pie = UI.Art(tile.front, "Cowpie", wide / 2 + 14, -66, 14, 14, "OVERLAY")
    tile.yours = UI.Line(tile.front, "GameFontHighlightSmall", 3, -68, wide - 6, "CENTER")
    MooSkin.Ink(tile.yours, "good")
    tile.less = UI.Line(tile.front, "GameFontNormalSmall", 6, -6, 60)
    MooSkin.Ink(tile.less, "warn")
    UI.Tip(tile, function() return tile.item and tile.item.name or "" end, function()
      local item = tile.item
      local price, full = 0, 0

      if item and item.number > 0 then
        price, full = Wardrobe.Price(item.part, item.number)
      end

      if not item or item.number == 0 or item.part == "race" or item.part == "hair" or item.part == "beard" then
        return nil
      elseif item.number == -1 then
        return "Everything of this kind that you don't have yet."
      elseif Wardrobe.Has(item.part, item.number) then
        return full > 0 and "All of your characters have it. A click puts it on." or "This one costs nothing."
      end

      return BN.Speak("%s. A click tries it on, and it only costs something when you buy it.", BN.Tongue(BN.Plural(price, "cowpie")))
        .. (price < full and " " .. BN.Speak("Tomorrow it costs %s again.", BN.Number(full)) or "")
    end)
  end

  local function Paint(tile, item)
    local what = item.part
    local on = Now()[what] == item.number
    local has = item.number < 1 or Wardrobe.Has(what, item.number)
    local aim, now, color = AIM[what], Now(), COLOR[what]
    local nothing, more = item.number == 0 and what ~= "hair", item.number == -1
    local pet = what == "pet" and Dolls.WARDROBE.pet[item.number]

    -- yourself, with that
    now[what] = max(0, item.number)

    if pet then
      now = Wardrobe.Named(pet.look)
    elseif what == "race" then
      -- the way they are, without what covers their faces
      local race = Dolls.RACES[max(1, item.number)]

      Other(now, max(1, item.number))
      now.hat, now.face, now.back, now.hand, now.neck, now.aura = 0, 0, 0, 0, 0, 0
      now.hair, now.tone, now.beard = race.scalp and race.hair or 0, race.tone or 0, race.chin or 0
    elseif color and (now[color] or 0) == 0 then
      now[color] = 1
    end

    if what == "hair" or what == "beard" or what == "face" then
      now.hat = 0
    end

    if what ~= "aura" then
      now.aura = 0
    end

    if what == "legs" then
      local top = Dolls.WARDROBE.top[now.top]

      now.top = top and top.leg and 1 or now.top
    end

    local letters = Wardrobe.Write(now)

    UI.Show(tile.none, nothing)
    UI.Show(tile.more, more)
    UI.Show(tile.doll, not nothing and not more)

    if tile.letters ~= letters .. what then
      tile.letters = letters .. what
      tile.doll:Size(aim[1])
      tile.doll:At(tile.doll.x, -ROOM - aim[2] * Doll.CE * aim[1])
      tile.doll:Face(aim[3], true)
      tile.doll:Do(what == "legs" and "walk" or "idle")
      tile.doll.pace = what == "legs" and 0.4 or nil
      tile.doll:Wear(now)
    end

    for _, line in ipairs(tile.on) do
      UI.Show(line, on)
    end

    local price, full = Wardrobe.Price(what, max(0, item.number))

    tile.name:SetText(item.name)
    MooSkin.Ink(tile.name, on and "goldink" or "ink")
    tile.price:SetText(has and "" or BN.Number(price))
    MooSkin.Ink(tile.price, price < full and "warn" or "soft")
    tile.yours:SetText(shop and has and "Yours" or "")
    tile.less:SetText(not has and price < full and BN.Speak("%d%% off", 100 - floor(price * 100 / full + 0.5)) or "")
    UI.Show(tile.pie, not has)
  end

  local function Buy()
    local one = Trying()

    if one and Wardrobe.Buy(one[1], one[2]) then
      try, bought = nil, GetTime()
      Wear(one[1], one[2])
      Casino.Sound("LOOTWINDOWCOINSOUND")
      Dress(true)
      part.figure:Feel("win", 3)
      part.figure:Jump(3)
      BN.Changed()
    end
  end

  local function Build(frame)
    Stage(frame)
    part.kinds = {}

    local list = KINDS[which]

    local function Set(value)
      kind, try = value, nil
      Dress(true)
      BN.Changed()
    end

    -- the shop has its kinds in a list, and the wardrobe in two rows
    if shop then
      part.drop = UI.Drop(frame, LEFT, -20, 200, list, function() return kind end, Set, 24)
      part.kinds[1] = part.drop
    end

    local half = #list / 2
    local wide = floor(WIDE / half) - 2

    for row = 1, shop and 0 or 2 do
      local words = {}

      for index = 1, half do
        local one = list[(row - 1) * half + index]

        words[index] = { one[1], one[2], wide }
      end

      part.kinds[row] = UI.Choice(frame, LEFT, -(row - 1) * 24, words, function() return kind end, Set, 22)
    end

    part.colors = {}

    for index = 1, 12 do
      part.colors[index] = Dot(frame, index)
    end

    -- where there's no color to choose
    part.count = UI.Label(frame, "GameFontHighlightSmall", LEFT + (shop and 212 or 4), shop and -20 or -54, WIDE - (shop and 212 or 8))
    MooSkin.Ink(part.count, "soft")
    part.grid = UI.Grid(frame, LEFT, -76, WIDE, COLUMNS, ROWS, TILE, Tile, Paint, Pick)

    local foot = UI.Box(frame, LEFT, -HIGH + FOOT, WIDE, FOOT, 0.72, 0.22)
    local left = shop and 66 or 12

    if shop then
      -- the one who works here
      part.seller = UI.Bust(foot, 33, -FOOT + 3, 50, 0.52, 58, FOOT - 5)
      part.seller:Letters(Casino.Keeper("shop"))
    end

    part.name = UI.Line(foot, "GameFontNormal", left, -9, 300 - left)
    part.says = UI.Label(foot, "GameFontHighlightSmall", left, -26, 302 - left)
    MooSkin.Ink(part.says, "soft")

    if shop then
      part.buy = UI.Button(foot, "", 308, -6, 166, Buy, "main", 26)
      part.other = UI.Button(foot, "To the wardrobe", 308, -35, 166, function() Casino.Go("wardrobe") end, "quiet", 20)
    else
      part.other = UI.Button(foot, "To the shop", 308, -6, 166, function() Casino.Go("shop") end, "plain", 24)
      part.any = UI.Button(foot, "Surprise me", 308, -33, 166, function()
        try, look = nil, Wardrobe.Any()
        Wardrobe.Save(look)
        Dress()
      end, "quiet", 21)
      UI.Tip(part.any, "Surprise me", "Somebody else by chance, out of all races and everything that you have.")
    end
  end

  local function Refresh()
    local now, one = Now(), Trying()
    local colors, name = Colors()

    for _, row in ipairs(part.kinds) do
      row:Refresh()
    end

    for index, dot in ipairs(part.colors) do
      UI.Show(dot, colors[index])
      UI.Show(dot.on, colors[index] and now[name] == index)

      if colors[index] then
        dot.back:SetTexture(Doll.Split(colors[index]))
      end
    end

    part.grid:Set(Items(), kind == "hair" and "This one has no hair to do." or "This one has no legs for trousers.", part.kind ~= kind)
    part.kind = kind

    local cowpies = Casino.Chips()
    local have, all = Wardrobe.Count()
    local own, most = Wardrobe.Count(kind)

    if colors[1] and not shop then
      part.count:SetText("")
    elseif kind == "offers" then
      part.count:SetText(BN.Speak("Three things cost less today, others in %s. The rest is what you can pay right now.", BN.Clock(select(3, Wardrobe.Offers()))))
    else
      part.count:SetText(most > 0 and BN.Speak("You have %d of %d", own, most) or "")
    end

    if not shop then
      part.name:SetText(BN.Speak("%s, the %s", BN.name, BN.Tongue(Dolls.RACES[look.race].name)))
      part.says:SetText(BN.Speak("You have %d of %d things from the shop, for all of your characters.", have, all))

      return
    end

    if one then
      local price = Wardrobe.Price(one[1], one[2])

      part.name:SetText(select(2, Thing(one[1], one[2])))
      part.says:SetText(cowpies >= price and "\"It was made for you, darling. And for all of your characters.\"" or BN.Speak("\"You need %s more. Moophisto lends them, darling.\"", BN.Tongue(BN.Plural(price - cowpies, "cowpie"))))
      part.buy:Words(BN.Speak("Buy it for %s", BN.Tongue(BN.Plural(price, "cowpie"))))
      part.buy:Usable(cowpies >= price)
    else
      part.name:SetText("Moodiste's shop")
      part.says:SetText(GetTime() - bought < BOUGHT and "\"Fabulous! Nobody will recognize you.\"" or have == all and "\"You've bought everything, darling. I can retire.\"" or "\"Look around, darling. Trying on costs nothing.\"")
    end

    UI.Show(part.buy, one)
  end

  return { build = Build, refresh = Refresh, busy = function() return false end,
    show = function()
      look, try, shown = Wardrobe.Mine(), nil, nil

      if shop and wish then
        kind, wish = wish, nil
      end

      Dress(true)
    end,
    leave = function()
      try, pull = nil, nil
    end,
    parts = function()
      local list = part.drop and { part.drop } or part.kinds and { unpack(part.kinds[1].buttons) } or nil

      for _, button in ipairs(not part.drop and part.kinds and part.kinds[2].buttons or {}) do
        list[#list + 1] = button
      end

      return { stage = part.stage, kinds = list, grid = part.grid, colors = part.colors and part.colors[1], buy = part.buy, any = part.any, figure = part.figure, turn = part.turn, faces = part.faces, other = part.other, pet = part.pet }
    end }
end

Casino.Views = Casino.Views or {}
Casino.Views.wardrobe, Casino.Views.shop = Make("wardrobe"), Make("shop")
