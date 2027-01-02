-- The page MooUI: the three layouts with a small picture of each, a switch for all of it, which pieces are there and what the line at the bottom shows, and the market with the layouts of other players.
-- See UiCore.lua and UiMarket.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, My = BN.UI, BN.MooUI
local Market = My.Market
local abs, ceil, floor, max, min = math.abs, math.ceil, math.floor, math.max, math.min
local format = string.format

local HIGH = 520
local WIDE = BN.WIDE
local CARD, GAP = 208, 14
local ROW = 40                          -- of the market's list
local LEFT = 384                        -- how wide that list is

local part = {}
local tab, chosen = "styles", nil       -- which side of the page, and the style that somebody looks at
local looked, order, only               -- the market: the offer that he looks at, its order, and the style that he wants to see

-- A small picture of a layout: every piece as a box in its color, at its place on a screen like yours

local GREEN, RED, GRAY, ORANGE, STEEL = { 0.3, 0.72, 0.53 }, { 0.87, 0.38, 0.35 }, { 0.5, 0.53, 0.59 }, { 0.945, 0.71, 0.2 }, { 0.42, 0.49, 0.61 }
local VIOLET, GOLD, PALE, DARK = { 0.58, 0.51, 0.84 }, { 0.965, 0.78, 0.39 }, { 0.86, 0.87, 0.89 }, { 0.67, 0.695, 0.74 }

-- in the three pictures next to each other: what differs, and what's the same. The picture stays dark, so these do, too.
local GOLDEN, QUIET = { 0.945, 0.71, 0.2 }, { 0.3, 0.33, 0.39 }

-- a piece -> its color, and how many boxes below each other or side by side it has
local LOOKS = { player = { GREEN }, target = { RED }, tot = { GRAY }, focus = { GRAY }, pet = { { 0.3, 0.55, 0.5 } }, party = { GREEN, 4 }, boss = { RED, 4 }, cast = { ORANGE }, targetcast = { ORANGE },
  focuscast = { ORANGE }, points = { GOLD, 0, 5 }, swing = { PALE }, effects = { VIOLET, 6 }, procs = { GOLD, 0, 8 }, xp = { VIOLET }, line = { DARK }, menu = { GRAY, 0, 9 } }

local function Preview(parent, x, y, width, most)
  local wide, high = My.Screen()
  local view = CreateFrame("Frame", nil, parent)
  local boxes, used = {}, 0
  -- a screen that's higher than 16:9 gets a narrower picture in the middle of its place, and not one that hides the name below it
  local scale = min(width / wide, (most or high) / high)

  -- it's a picture of the game, so it looks the same in the light look and in the dark one
  MooSkin.Keep(view)
  view:SetPoint("TOPLEFT", x + (width - wide * scale) / 2, y)
  width = wide * scale
  view:SetWidth(width)
  view:SetHeight(floor(high * scale + 0.5))
  view.sky = UI.Fill(view, 0.17, 0.2, 0.25, 1)
  view.ground = view:CreateTexture(nil, "BORDER")
  view.ground:SetTexture(0.12, 0.145, 0.175, 1)
  view.ground:SetPoint("BOTTOMLEFT")
  view.ground:SetPoint("BOTTOMRIGHT")
  view.ground:SetHeight(view:GetHeight() * 0.56)
  view.you = view:CreateTexture(nil, "ARTWORK")
  view.you:SetTexture(BN.ART .. "Head")
  view.you:SetPoint("CENTER", 0, view:GetHeight() * 0.03)
  view.you:SetWidth(width * 0.09)
  view.you:SetHeight(width * 0.09)

  -- one box, from the middle of the picture
  local function Box(left, low, wideness, highness, color, alpha)
    used = used + 1

    local box = boxes[used] or view:CreateTexture(nil, "OVERLAY")

    boxes[used] = box
    box:SetTexture(color[1], color[2], color[3], alpha or 1)
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", view, "CENTER", left * scale, low * scale)
    box:SetWidth(max(1, wideness * scale))
    box:SetHeight(max(1, highness * scale))
    box:Show()
  end

  -- among: the layouts that it's next to. Then whatever stands somewhere else than in all of those is golden, and the rest is quiet.
  function view:Draw(layout, among)
    used = 0

    local function Alike(other, id, px, py, w, h)
      local there = other.at[id]

      if not there or there.off then
        return false
      end

      local x, y, wideness, highness = My.Where(id, there, wide, high)

      return abs(x - px) < 2 and abs(y - py) < 2 and abs(wideness - w) < 2 and abs(highness - h) < 2
    end

    for _, piece in ipairs(My.pieces) do
      local at = layout.at[piece.id]

      if at and not at.off then
        local px, py, w, h = My.Where(piece.id, at, wide, high)
        local left, low = px - w / 2, py - h / 2
        local look, alpha, tone = LOOKS[piece.id], at.fade and 0.35 or 1, nil

        if among then
          tone = GOLDEN

          for _, other in ipairs(among) do
            if other ~= layout and Alike(other, piece.id, px, py, w, h) then
              tone = QUIET
            end
          end
        end

        if piece.bar then
          local size = (at.size or 100) / 100
          local many = min(piece.bar.count, My.ROWS[at.rows or 0] or piece.bar.count)
          local step = piece.bar.step * size

          for index = 1, piece.bar.count do
            Box(left + (index - 1) % many * step, low + floor((index - 1) / many) * step, step - 5 * size, step - 5 * size, tone or STEEL, alpha)
          end
        elseif look then
          local down, over = look[2] or 1, look[3] or 1

          if down > 1 then
            for index = 1, down do
              Box(left, low + (index - 1) * h / down, w, h / down * 0.6, tone or look[1], alpha)
            end
          elseif over > 1 then
            for index = 1, over do
              Box(left + (index - 1) * w / over, low, w / over - 6, h, tone or look[1], alpha)
            end
          else
            Box(left, low, w, h, tone or look[1], alpha)
          end
        end
      end
    end

    for index = used + 1, #boxes do
      boxes[index]:Hide()
    end
  end

  return view
end

My.Preview = Preview

-- What a click does

local function Fight()
  if InCombatLockdown() then
    BN.Say("Not in a fight. The game doesn't let anybody move these things then.")

    return true
  end
end

local function On(run)
  if My.Rival() then
    UI.Ask("ElvUI is on", "ElvUI and MooUI would lie on top of each other, so only one of them can be on. Your ElvUI settings stay as they are.", "ElvUI off, MooUI on", function()
      run()
      My.Mine().on, My.Mine().fresh = true, true
      My.Aside(true)
      BN.Elvui.Switch(false)
    end)

    return
  end

  UI.Ask("Switch MooUI on?", "The game loads its interface again for that. It takes a few seconds, and nothing gets lost. Then you look around, and one click brings everything back as it was.", "Yes, show me", function()
    run()
    My.Switch(true)
  end)
end

local function Off()
  UI.Ask("Switch MooUI off?", "The game loads its interface again, and everything looks as it did before. Your layouts stay here.", "Yes, switch it off", function() My.Switch(false) end)
end

-- One of the layouts on the screen, with a way back. name, id: see My.Wear. by: whose it is
local function Try(layout, name, id, by)
  if Fight() then
    return
  end

  local copy = My.Read(My.Code(layout))

  if not My.Built() then
    On(function() My.Wear(copy, name, id) end)

    return
  end

  My.Wear(copy, name, id)
  My.Ask(by and by ~= BN.name and BN.Speak("\"%s\" by %s", name, by) or BN.Tongue(name), "This is how it looks.", false)
end

-- "Keep it" and "Back": a small window at the top, because one wants to see everything else. first: MooUI has just been switched on.
local ask

function My.Ask(title, text, first)
  if not ask then
    ask = MooSkin.Night(CreateFrame("Frame", "MooUIAsk", UIParent))
    ask:SetFrameStrata("DIALOG")
    ask:SetToplevel(true)
    ask:EnableMouse(true)
    ask:SetWidth(452)
    ask:SetHeight(92)
    MooSkin.Fill(UI.Soft(ask, nil, 10), "ground")
    UI.Edge(ask, 0.8)
    UI.Moo(ask, 28, 12, -12, 40)
    ask.title = UI.Line(ask, "GameFontNormalLarge", 62, -13, 376)
    ask.text = MooSkin.Ink(UI.Line(ask, "GameFontHighlight", 62, -35, 376), "soft")
    ask.keep = UI.Button(ask, "Keep it", 302, -62, 138, function()
      ask:Hide()
      My.Mine().fresh = nil
    end, "main", 22)
    ask.show = UI.Button(ask, "", 157, -62, 138, function()
      if ask.first then
        BN.Tour:Start("mooui")
      else
        ask:Hide()
        My.Move(true)
      end
    end, "plain", 22)
    ask.chat = UI.Line(ask, "GameFontHighlightSmall", 14, -62, 142)
    ask.chat:SetText("It lies on your chat.")
    MooSkin.Ink(ask.chat, "warn")
    ask.room = UI.Button(ask, "Room for the chat", 157, -57, 138, function()
      My.MakeRoom()
      ask:Fit()
    end, "plain", 22)
    UI.Tip(ask.room, "Room for the chat", "Your chat stays where it is, and as big as it is. The bars go next to it, and your health bar comes closer to your target's.")
    ask.aside = UI.Button(ask, "Move my chat", 302, -57, 138, function()
      BN.Safe(My.MoveChat)
      ask:Fit()
    end, "plain", 22)
    UI.Tip(ask.aside, "Move my chat", "It gets smaller and goes into the lower left corner, below your health bar. It's back where it was when you switch MooUI off.")
    ask.back = UI.Button(ask, "", 12, -62, 138, function()
      ask:Hide()
      My.Mine().fresh = nil

      if ask.first then
        My.Switch(false)
      elseif not Fight() then
        My.Back()
      end
    end, "quiet", 22)
  end

  -- the line about the chat is only there as long as it's in the way
  function ask:Fit()
    local touches = My.InTheWay()
    local down = touches and -88 or -62

    UI.Show(self.chat, touches)
    UI.Show(self.room, touches)
    -- Moo Chat's window has its size and its place from you
    UI.Show(self.aside, touches and not BN.ChatWindow())
    self:SetHeight(touches and 118 or 92)
    self.back:SetPoint("TOPLEFT", 12, down)
    self.show:SetPoint("TOPLEFT", 157, down)
    self.keep:SetPoint("TOPLEFT", 302, down)
    My.Sized(self, -36)
  end

  ask.first = first
  ask:Fit()
  ask.title:SetText(title)
  ask.text:SetText(text)
  ask.show:Words(first and "New to MooUI?" or "Move things")
  ask.back:Words(first and "Back to how it was" or "Back to mine")
  ask:Show()
  ask:Raise()
end

function My.Asking()
  return ask and ask:IsShown() or false
end

-- a fight: the question waits
BN.On("PLAYER_REGEN_DISABLED", function()
  if ask and ask:IsShown() then
    ask:Hide()
    ask.later = true
  end
end)

BN.On("PLAYER_REGEN_ENABLED", function()
  if ask and ask.later then
    ask.later = nil
    ask:Show()
  end
end)

BN.Start(function()
  BN.After(3, function()
    if My.Built() and My.Mine().again then
      -- a part of Ebonhold's own interface was back on: it's off again after the next time that the interface loads
      My.Mine().again = nil
      UI.Ask("MooUI: load the interface again?", "Ebonhold had switched some of its own frames on again, so now some things are there twice. They're off again as soon as the interface has loaded once more.", "Yes, load it", ReloadUI)
    elseif My.Built() and My.Mine().fresh then
      My.Ask(BN.Tongue("This is MooUI"), BN.Tongue("Everything can be moved, and one click brings the old look back."), true)
    end
  end)
end)

-- The three styles

local TIPS = { on = "Frames, bars, cast bars and one line with your numbers. It's made for Ebonhold: Torment and prestige at the frames, your Echoes' short buffs large next to you, and health that's readable in the billions.",
  back = "MooUI takes the place of the usual frames and bars. \"Switch MooUI off\" brings them back." }

local function Worn()
  local set = My.On() and My.Set()

  return set
end

-- what's below the tabs: no card around all of it, the window is one already
local function Side(frame)
  local side = CreateFrame("Frame", nil, frame)

  side:SetPoint("TOPLEFT", 0, -34)
  side:SetWidth(WIDE)
  side:SetHeight(HIGH - 95)

  return side
end

local function Hair(side, y)
  local line = side:CreateTexture(nil, "BORDER")

  line:SetPoint("TOPLEFT", 0, y)
  line:SetWidth(WIDE)
  line:SetHeight(1)
  MooSkin.Hair(line, true)
  MooSkin.Fill(line, "line")

  return line
end

local ADDS = "One more bar with as many slots as you like. Drag it anywhere, and put skills, items, macros and mounts on it. It's only there for this character."

local function Styles(frame)
  local side = Side(frame)

  part.styles = side
  side.title = UI.Line(side, "GameFontNormalLarge", 0, 0, WIDE)
  side.text = MooSkin.Ink(UI.Label(side, "GameFontHighlightSmall", 0, -22, WIDE), "soft")
  side.cards = {}

  for index, one in ipairs(Market.BUILT) do
    local card = CreateFrame("Button", nil, side)
    local style = My.STYLE[one.style]

    card.style = one.style
    card:SetPoint("TOPLEFT", (index - 1) * (CARD + GAP), -56)
    card:SetWidth(CARD)
    card:SetHeight(150)
    MooSkin.Fill(UI.Soft(card, nil, 8), "card")
    MooSkin.Fill(UI.Soft(card, "HIGHLIGHT", 8), "veil")
    card.edge = UI.Edge(card, 0.35)
    card.view = Preview(card, 8, -8, CARD - 16, 100)
    card.name = UI.Line(card, "GameFontNormal", 10, -113, CARD - 20)
    card.name:SetText(style.title)
    card.tick = MooSkin.Fill(UI.Art(card, "Tick", 10, -131, 10, 10), "good")
    card.fits = MooSkin.Ink(UI.Line(card, "GameFontHighlightSmall", 24, -130, CARD - 34), "good")
    card:SetScript("OnClick", function(self)
      chosen = self.style
      BN.Changed()
    end)
    side.cards[index] = card
  end

  side.about = MooSkin.Ink(UI.Label(side, "GameFontHighlightSmall", 0, -214, WIDE), "soft")
  side.main = UI.Button(side, "", 0, -258, 176, function()
    if not My.Built() or side.main.style then
      Try(My.Fresh(chosen), My.STYLE[chosen].title, Market.BUILT[chosen == "melee" and 1 or chosen == "caster" and 2 or 3].id)
    else
      My.Move(true)
    end
  end, "main", 28)
  side.move = UI.Button(side, "Move things", 184, -258, 130, function() My.Move(true) end, "plain", 28)
  side.add = UI.Button(side, "Add a bar", 184, -258, 130, function(self) My.Own.Menu(self) end, "plain", 28)
  UI.Tip(side.add, "Add a bar", ADDS)
  side.back = UI.Button(side, "The one before", 322, -258, 130, function()
    if not Fight() then
      My.Back()
    end
  end, "quiet", 28)
  UI.Tip(side.back, "The one before", function()
    local set = Worn()

    return set and set.was and BN.Speak("Back to \"%s\".", BN.Tongue(set.was.name or "")) or nil
  end)
  side.off = UI.Button(side, "Switch MooUI off", WIDE - 150, -258, 150, Off, "quiet", 28)
  -- as long as it's off there's nothing to set up, and two quiet lines say what comes
  side.safe = MooSkin.Ink(UI.Line(side, "GameFontHighlightSmall", 0, -296, WIDE), "soft")
  side.safe:SetText("One click brings your old screen back.")
  side.later = MooSkin.Ink(UI.Line(side, "GameFontHighlightSmall", 0, -314, WIDE), "soft")
  side.later:SetText("Health bars, numbers and the rest come here once it's on.")
  side.when = {}

  local function When(piece)
    side.when[#side.when + 1] = piece

    return piece
  end

  When(Hair(side, -298))
  When(UI.Line(side, "GameFontHighlightSmall", 0, -314, 120)):SetText("Health bars")
  side.health = UI.Choice(side, 128, -310, { { "class", "Class color", 100, "Players in the color of their class, everybody else by what he thinks of you." }, { "calm", "Dark", 100, "All bars are dark, and only the names have a color." },
    { "smooth", "Green to red", 100, "The less health, the redder." } }, function() return My.Layout().health end, function(value)
    My.Layout().health = value
    My.Save()
  end)
  When(UI.Line(side, "GameFontHighlightSmall", 0, -338, 120)):SetText("Numbers on them")
  side.texts = UI.Choice(side, 128, -334, { { "short", "812M  76%", 100 }, { "full", "All digits", 100 }, { "percent", "76%", 100 }, { "none", "None", 100 } }, function() return My.Layout().texts end, function(value)
    My.Layout().texts = value
    My.Save()
  end)
  side.second = UI.Tick(side, "My two talent sets get separate layouts", 0, -364, WIDE / 2 - 10, function(on)
    local set = BN.Under(My.Mine(), "set")

    if on then
      -- it begins as what you see right now
      local one = My.Set()

      set[2] = one and { name = one.name, code = one.code, id = one.id } or { name = My.StyleName(My.Fits(BN.class)), code = My.Code(My.Layout()) }
    else
      set[1], set[2] = set[1] or set[2], nil
    end

    BN.Changed()
  end)
  side.calm = UI.Tick(side, "Hide the small module bar and the purse", WIDE / 2, -364, WIDE / 2, function(on)
    BN.opt.mooalone = on
    BN.Changed()
  end)
  UI.Tip(side.calm, "Hide the small module bar and the purse", "The info line has all of that: the menu next to the small bull, and your numbers.")
  side.glow = UI.Tick(side, "My health bar glows red in a fight", 0, -388, WIDE / 2 - 10, function(on)
    BN.opt.combatglow = on
    BN.Changed()
  end)
  UI.Tip(side.glow, "My health bar glows red in a fight", "A soft red light comes and goes as long as you fight. Below 35% of your health it's twice as fast, and the whole bar is red.")
  side.copy = UI.Button(side, "Copy my layout", WIDE / 2, -386, 159, function()
    UI.CodeBox("Your layout as a code", "Ctrl-C copies it. Whoever gets it opens this page and clicks \"Paste a layout\".", My.Code(My.Layout(), true))
  end, "quiet", 22)
  side.paste = UI.Button(side, "Paste a layout", WIDE / 2 + 167, -386, 159, function()
    UI.CodeBox("A layout from a code", "Put the code in here with Ctrl-V. It begins with MU1.", nil, "Try it", function(text)
      local layout = My.Read(string.match(text or "", "MU1[%w_%-%.]+"))

      if not layout then
        UI.CodeWarn("That's no code for a layout. It begins with MU1, and all of it has to be in here.")

        return false
      end

      Try(layout, BN.Tongue("From a code"), nil)
    end)
  end, "quiet", 22)

  for _, piece in ipairs({ side.second, side.calm, side.glow, side.copy }) do
    When(piece)
  end
end

local function PaintStyles()
  local side, set, built = part.styles, Worn(), My.Built()
  local fits = My.Fits(BN.class)
  local wears = built and set and My.Layout().style or nil
  local own = set and set.id ~= Market.BUILT[1].id and set.id ~= Market.BUILT[2].id and set.id ~= Market.BUILT[3].id

  chosen = chosen or wears or fits
  side.title:SetText(built and set and BN.Speak("On your screen: %s", BN.Tongue(set.name or "")) or BN.Tongue("A look of its own for your screen"))
  side.text:SetText(BN.Tongue(built and TIPS.back or TIPS.on))

  if not side.drawn then
    local three = {}

    for index, one in ipairs(Market.BUILT) do
      three[index] = My.Fresh(one.style)
    end

    for index, card in ipairs(side.cards) do
      card.view:Draw(three[index], three)
    end

    side.drawn = true
  end

  for _, card in ipairs(side.cards) do
    local using = wears == card.style and not own

    card.fits:SetText(using and "You're using this one" or fits == card.style and "Best for your class" or "")
    UI.Show(card.tick, using or fits == card.style)

    for _, line in ipairs(card.edge) do
      MooSkin.Fill(line, card.style == chosen and "gold" or "line")
    end
  end

  side.about:SetText(My.STYLE[chosen].tip)

  -- the gold button does what's next
  side.main.style = built and (wears ~= chosen or own)
  side.main:Words(not built and "Try it" or side.main.style and "Use this one" or "Move things")
  UI.Show(side.move, built and side.main.style)
  UI.Show(side.add, built and not side.main.style)
  UI.Show(side.back, built and set and set.was)
  UI.Show(side.off, built)
  UI.Show(side.safe, not built)
  UI.Show(side.later, not built)

  for _, piece in ipairs(side.when) do
    UI.Show(piece, built)
  end

  for _, choice in ipairs({ side.health, side.texts }) do
    for _, button in ipairs(choice.buttons) do
      UI.Show(button, built)
    end
  end

  side.paste:SetPoint("TOPLEFT", WIDE / 2 + 167, built and -386 or -261)
  side.health:Refresh()
  side.texts:Refresh()

  side.second:Set(BN.Under(My.Mine(), "set")[2] ~= nil)
  side.calm:Set(BN.opt.mooalone)
  side.glow:Set(BN.opt.combatglow)
end

-- The pieces

local THIRD = floor(WIDE / 3)
local GROUPS = { { "units", "Health bars" }, { "fight", "In a fight" }, { "bars", "Bars and buttons" } }

local function Pieces(frame)
  local side = Side(frame)
  local rows = 0

  part.pieces = side
  side.ticks, side.items = {}, {}

  for column, group in ipairs(GROUPS) do
    local left, row = (column - 1) * THIRD, 0

    UI.Line(side, "GameFontNormal", left, -2, THIRD - 8):SetText(group[2])

    for _, piece in ipairs(My.pieces) do
      if piece.group == group[1] then
        local tick = UI.Tick(side, piece.title, left, -26 - row * 21, THIRD - 8, function(on)
          if Fight() then
            BN.Changed()

            return
          end

          local at = My.At(piece.id)

          at.off = not on or nil

          if My.Built() then
            My.Arrange()
          end

          My.Save()

          -- the game's own one only comes back when its interface loads again
          if My.Built() and My.Aside(true) then
            side.note:SetText(BN.Tongue("The game's own one comes back or goes with the next /reload."))
          end
        end)

        UI.Tip(tick, piece.title, piece.tip)
        tick.piece = piece
        side.ticks[#side.ticks + 1] = tick
        row = row + 1
      end
    end

    -- one more of them, and it's in the middle of the screen right after that
    if group[1] == "bars" then
      side.add = UI.Button(side, "Add a bar", left, -30 - row * 21, 130, function(self) My.Own.Menu(self) end, "quiet", 20)
      UI.Tip(side.add, "Add a bar", ADDS)
      row = row + 1
    end

    rows = max(rows, row)
  end

  local down = -26 - rows * 21 - 20

  Hair(side, down + 12)
  UI.Line(side, "GameFontNormal", 0, down, WIDE):SetText("What the info line shows")

  for index, item in ipairs(My.ITEMS) do
    local column, row = (index - 1) % 3, floor((index - 1) / 3)
    local tick = UI.Tick(side, item[2], column * THIRD, down - 24 - row * 21, THIRD - 8, function(on)
      local layout, text = My.Layout(), ""

      -- in the order of the list, so it's the same for everybody
      for _, one in ipairs(My.ITEMS) do
        local there = string.find(layout.line or "", one[1], 1, true) ~= nil

        if one == item and on or one ~= item and there then
          text = text .. one[1]
        end
      end

      layout.line = text
      My.Save()
    end)

    if type(item[5]) == "string" then
      UI.Tip(tick, item[2], item[5])
    end

    tick.item = item
    side.items[index] = tick
  end

  side.note = UI.Label(side, "GameFontHighlightSmall", 0, down - 24 - ceil(#My.ITEMS / 3) * 21 - 6, WIDE)
  MooSkin.Ink(side.note, "soft")
end

local function PaintPieces()
  local side = part.pieces

  for _, tick in ipairs(side.ticks) do
    tick:Set(not My.At(tick.piece.id).off)
  end

  UI.Show(side.add, My.Built())

  for _, tick in ipairs(side.items) do
    tick:Set(string.find(My.Layout().line or "", tick.item[1], 1, true) ~= nil)
  end
end

-- The market

local function Count(number, one, many)
  return number == 1 and BN.Tongue(one) or BN.Speak(many, number)
end

local STYLES = { { false, "All", 56 }, { "melee", "Melee", 72 }, { "caster", "Caster", 72 }, { "ranged", "Ranged", 76 } }
local ORDERS = { { "likes", "Most liked" }, { "users", "Played most" }, { "new", "New ones first" } }

-- Offers what's on the screen: it needs a name, and that's all
local offer

local function Offer()
  if not My.Built() then
    BN.Say("Switch MooUI on first. What you share is what you see on your screen.")

    return
  end

  if not offer then
    offer = UI.Popup("MooUIOffer", 400, 176)
    offer.title = UI.Line(offer, "GameFontNormal", 20, -18, 360)
    offer.title:SetText("Share your layout")
    offer.text = MooSkin.Ink(UI.Label(offer, "GameFontHighlightSmall", 20, -40, 360), "soft")
    offer.text:SetText("Everybody with Bull Necessities by Moophisto can try it then, and like it. With the name of one of yours it takes its place. Only places and sizes go along, nothing about you but your name.")
    offer.name = UI.Input(offer, 20, -92, 360, 24, "Give it a name", nil, function() offer.go() end)
    offer.warn = UI.Line(offer, "GameFontHighlightSmall", 20, -116, 360)
    MooSkin.Ink(offer.warn, "warn")
    offer.go = function()
      local ok, why = Market.Share(offer.name:GetText())

      if ok then
        offer:Hide()
        tab, order = "market", "new"
        BN.Say("Your layout is on the market now.")
        BN.Changed()
      else
        offer.warn:SetText(why)
      end
    end
    UI.Button(offer, "Share it", 20, -138, 176, function() offer.go() end, "main", 26)
    UI.Button(offer, "Not now", 204, -138, 176, function() offer:Hide() end, "quiet", 26)
  end

  local set = My.Set()

  offer.warn:SetText("")
  offer.name:SetText(set and set.id and not string.find(set.id, "^Moo1") and set.name or "")
  offer:Show()
  offer:Raise()
  offer.name:SetFocus()
end

My.Offer = Offer

local function MarketSide(frame)
  local side = Side(frame)

  part.market = side
  side.style = UI.Choice(side, 0, 0, STYLES, function() return only or false end, function(value)
    only = value or nil
    BN.Changed()
  end)
  side.order = UI.Drop(side, 290, 0, LEFT - 290, ORDERS, function() return order or "likes" end, function(value)
    order = value
    BN.Changed()
  end, 20)
  side.list = UI.List(side, 0, -28, LEFT, 9, ROW, function(row)
    row.view = Preview(row, 6, -4, 60, ROW - 8)
    row.name = UI.Line(row, "GameFontNormal", 76, -5, LEFT - 184)
    row.by = UI.Line(row, "GameFontHighlightSmall", 76, -22, LEFT - 184)
    row.likes = UI.Line(row, "GameFontHighlightSmall", LEFT - 104, -6, 92, "RIGHT")
    row.users = UI.Line(row, "GameFontHighlightSmall", LEFT - 104, -22, 92, "RIGHT")
    MooSkin.Ink(row.users, "soft")
  end, function(row, item)
    if row.drew ~= item.id .. item.at then
      row.drew = item.id .. item.at
      row.view:Draw(item.layout)
    end

    row.name:SetText(item.built and BN.Tongue(item.name) or item.name)
    MooSkin.Ink(row.by, item.worn and "good" or "soft")
    row.by:SetText(item.worn and "You're using this one" or BN.Speak("made by %s", item.by))
    MooSkin.Ink(row.likes, item.liked and "goldink" or "ink")
    row.likes:SetText(item.likes > 0 and Count(item.likes, "1 likes it", "%d like it") or "")
    row.users:SetText(item.users > 0 and Count(item.users, "1 player uses it", "%d players use it") or "")
  end, function(item)
    looked = item.id
    BN.Changed()
  end)

  local from = LEFT + 20
  local wide = WIDE - from

  side.view = Preview(side, from, -28, wide)

  local down = -28 - side.view:GetHeight() - 12

  side.name = UI.Line(side, "GameFontNormalLarge", from, down, wide)
  side.by = MooSkin.Ink(UI.Label(side, "GameFontHighlightSmall", from, down - 22, wide), "soft")
  side.try = UI.Button(side, "Try it", from, down - 64, wide, function()
    if side.item then
      Try(side.item.layout, side.item.built and My.STYLE[side.item.style].title or side.item.name, side.item.id, side.item.by)
    end
  end, "main", 28)
  side.like = UI.Button(side, "", from, down - 100, wide, function()
    if side.item and Market.Like(side.item.id) == false then
      BN.Say("That's as many as one can like. Click the button on another one to take a like back.")
    end
  end, "plain", 24)
  UI.Tip(side.like, "Every account counts once", "No matter with how many characters you play. Whatever people like most is at the top.")
  side.take = UI.Button(side, "Take it off the market", from, down - 132, wide, function()
    if side.item then
      local id = side.item.id

      UI.Ask("Take it off the market?", "Nobody new gets it then. Whoever plays with it already keeps it.", "Yes, take it back", function() Market.TakeBack(id) end)
    end
  end, "quiet", 22)
  side.offer = UI.Button(side, "Share my layout", 0, -28 - 9 * ROW - 8, 176, Offer, "plain", 24)
  side.state = UI.Line(side, "GameFontHighlightSmall", 188, -28 - 9 * ROW - 14, WIDE - 188)
  MooSkin.Ink(side.state, "soft")
end

local function PaintMarket()
  local side = part.market
  local list = Market.List(only, order or "likes")
  local item

  for _, one in ipairs(list) do
    item = one.id == looked and one or item
  end

  item = item or list[1]
  side.item, side.list.selected = item, item
  side.style:Refresh()
  side.order:Refresh()
  side.list:Set(list)

  if item then
    if side.drew ~= item.id .. item.at then
      side.drew = item.id .. item.at
      side.view:Draw(item.layout)
    end

    side.name:SetText(item.built and BN.Tongue(item.name) or item.name)
    side.by:SetText(BN.Speak("%s, by %s", BN.Tongue(My.STYLE[item.style].title), item.by) .. "\n" .. (item.likes > 0 and Count(item.likes, "1 likes it", "%d like it") .. ", " or "")
      .. (item.users > 0 and Count(item.users, "1 player uses it", "%d players use it") or BN.Tongue(item.likes > 0 and "nobody uses it yet" or "New, nobody uses it yet.")))
    side.try:Words(item.worn and My.Built() and "Back to the original" or "Try it")
    side.like:Words(item.liked and "You like it. Take that back" or "I like it")
    side.like:Look(item.liked and "on" or "quiet")
  end

  for _, one in ipairs({ side.view, side.name, side.by, side.try, side.like }) do
    UI.Show(one, item)
  end

  UI.Show(side.take, item and item.mine)
  side.offer:Usable(My.Built())
  side.state:SetText(BN.Channel.Trouble() or Market.Asking() and "Looking for other players' layouts. This takes a moment." or My.Built() and "" or "To share your own, switch MooUI on first.")
end

-- what the walkthrough points at on the screen itself
function My.Parts()
  local parts = { page = My.Root() }

  for _, piece in ipairs(My.pieces) do
    local frame = not My.At(piece.id).off and My.Frame(piece.id) or nil

    -- the name above it belongs to it, too
    parts[piece.id] = frame and (piece.id == "player" or piece.id == "target") and { frame, 0, 17, piece.wide, piece.high + 17 } or frame
  end

  parts.bull = My.by.line.line and My.by.line.line.bull or nil

  return parts
end

-- All of it

local TABS = { { "styles", "Layouts", 100 }, { "pieces", "Show and hide", 126 }, { "market", "Marketplace", 120 } }

local function Turn(value)
  tab = value

  if value == "market" then
    Market.Ask()
  end

  BN.Changed()
end

function My.Turn(value) Turn(value) end

local function Build(frame)
  part.tabs = UI.Choice(frame, 0, 0, TABS, function() return tab end, Turn, 24, true)
  part.new = UI.Button(frame, "New to MooUI?", WIDE - 136, 0, 136, function() BN.Tour:Start("mooui") end, "quiet", 24)
  Styles(frame)
  Pieces(frame)
  MarketSide(frame)
end

local function Refresh()
  part.tabs:Refresh()

  for _, one in ipairs(TABS) do
    UI.Show(part[one[1]], tab == one[1])
  end

  if tab == "styles" then
    PaintStyles()
  elseif tab == "pieces" then
    PaintPieces()
  else
    PaintMarket()
  end
end

BN.Page({ name = "mooui", title = "MooUI", plain = "your screen", moo = 28, big = { WIDE + 28, HIGH }, tip = "A look of its own for your screen: frames, bars and one line with your numbers. Ready for melee, casters "
  .. "and ranged classes, everything can be moved, and there's a marketplace for layouts.", build = Build, refresh = Refresh, parts = function()
    return setmetatable({ cards = part.styles and part.styles.cards, main = part.styles and part.styles.main, health = part.styles and part.styles.health, ticks = part.pieces and part.pieces.ticks,
      items = part.pieces and part.pieces.items, list = part.market and part.market.list, like = part.market and part.market.like, offer = part.market and part.market.offer }, { __index = part })
  end, at = function() return tab end, show = function(value)
    if value == "market" or value == "pieces" or value == "styles" then
      Turn(value)
    end
  end })
