-- The small bar with what you can spend: Soul Ashes, Soul Shards, Orbs of Lost Memories and Soul Essence, and Artisan Souls for whoever wants them, too.
-- Behind ashes and shards stands, a little paler, what this life has brought so far. That can be spent after an offering to a Spirit Healer, or when the
-- life is over. Drag the bar anywhere. A click on a number opens the page for it, and a right-click shows what else the bar can do.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Tree, Echoes = BN.UI, BN.Tree, BN.Echoes
local find, format, gmatch, match = string.find, string.format, string.gmatch, string.match
local ceil, max = math.ceil, math.max

local HIGH, ICON = 24, 16
local EDGE, SPACE, UP = 8, 12, 20       -- from the rim, between two numbers, and from one line to the next when it stands upright
local ICONS = "Interface\\Icons\\"

-- run: the name that Ebonhold has for what this life has brought. page: what a click opens.
local CELLS = {
  { "torment", "Your Torment", "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", opt = "pursetorment" },
  { "ash", "Soul Ashes", "inv_soulash", run = "soulPoints", page = { "ash", "soul" }, tip = "They buy the steps of the skill tree. Everything that you kill brings some." },
  { "shard", "Soul Shards", "inv_10_jewelcrafting3_soulcage_frost", run = "soulShards", page = { "ash", "soul" },
    tip = "They buy steps of the skill tree, too. They come when all bosses of a dungeon or a raid are dead." },
  { "orb", "Orbs of Lost Memories", "inv_112_arcane_orb", page = { "echoes", "mine" },
    tip = "One orb forgets a stack of an Echo and brings a new choice of three. The dungeon finder gives three for every dungeon." },
  { "essence", "Soul Essence", "inv_misc_supersoulash", page = { "ash", "essence" }, tip = "It buys its own steps in the skill tree. It comes from a prestige, and you never lose it." },
  { "artisan", "Artisan Souls", "ability_argus_soulbombdebufflarge", page = { "ash", "artisan" }, opt = "purseartisan",
    tip = "They buy the steps for gathering and crafting. They come from the call board's crafting contracts." },
  { "siege", "Wintergrasp", "INV_Misc_Bomb_05", opt = "pursesiege" },
}

local COLORS = { orb = { 0.72, 0.72, 1 }, torment = { 1, 0.42, 0.36 }, siege = { 0.95, 0.78, 0.45 } }

-- these two aren't money: what they say, and their tooltip
local SAYS = {
  torment = { function() return BN.Torment.Short() end, function() return BN.Torment.Words(), BN.Torment.Tip() end },
  siege = { function() return BN.Siege.Short() end, function()
    local state = BN.Siege.State()

    return state.wait and BN.Speak("Wintergrasp: next battle in %s", BN.Clock(state.wait)) or BN.Tongue("Wintergrasp"), BN.Tongue(BN.Siege.Words()) .. "\n" .. BN.Tongue("Click: who signs you up, and where.")
  end },
}

for currency, color in pairs(Tree.MONEY) do
  COLORS[currency] = color
end

local Purse = {}

BN.Purse = Purse

local bar
local told = {}                         -- what the server has said, currency -> how much can be spent
local asked                             -- when it was asked

-- The server says it with every change: "selected,ashes to spend,ashes in all,places" and then two numbers for each of the others
local function Read(text, first)
  local list = {}

  for number in gmatch(match(text, "^[^_]*") or "", "%d+") do
    list[#list + 1] = tonumber(number)
  end

  told.ash = list[first] or told.ash

  for index, currency in ipairs({ "shard", "essence", "artisan" }) do
    told[currency] = list[first + (first == 2 and 1 or 0) + index * 2] or told[currency]
  end

  BN.Changed()
end

BN.Hear("3", function(text) Read(text, 2) end)
BN.Hear("15", function(text) Read(text, 1) end)

-- How much there is, or nil as long as the server hasn't said it
function Purse.Amount(name)
  if name == "orb" then
    return Echoes.Orbs()
  elseif Tree.Ready() then
    return tonumber((BN.Call(Tree.Bridge().Pool, name))) or 0
  end

  return told[name]
end

-- what this life has brought so far
function Purse.Life(name)
  for _, cell in ipairs(CELLS) do
    if cell[1] == name and cell.run then
      return tonumber(BN.Run()[cell.run]) or 0
    end
  end

  return 0
end

function Purse.Frame()
  return bar
end

-- what stands in second place: a number of this life, or one that isn't there yet
local function Soft(text)
  local red, green, blue = unpack(MooSkin.TONES.dark.soft)

  return format("|cff%02x%02x%02x%s|r", red * 255, green * 255, blue * 255, text)
end

local function Open(cell, owner)
  if cell[1] == "torment" then
    return BN.Torment.OpenList(owner)
  elseif cell[1] == "siege" then
    PlaySound("igCharacterInfoTab")

    return BN.PageOpen("siege") and BN.ClosePage("siege") or BN.OpenPage("siege")
  end

  local page, more = cell.page[1], cell.page[2]

  if BN.PageOpen(page) then
    BN.ClosePage(page)
  elseif not BN.opt[page == "ash" and "ownash" or "ownechoes"] then
    BN.Switch.Theirs(page)
  else
    PlaySound("igCharacterInfoTab")
    BN.OpenPage(page, more)
  end
end

-- what one of them is, how much of it there is and where it comes from, as lines of the tooltip
local function Explain(cell)
  local have, life = Purse.Amount(cell[1]), Purse.Life(cell[1])

  GameTooltip:AddLine(BN.Tongue(cell[2]), COLORS[cell[1]][1], COLORS[cell[1]][2], COLORS[cell[1]][3])
  GameTooltip:AddDoubleLine(BN.Tongue("To spend"), have and BN.Number(have) or "?", 0.85, 0.8, 0.88, 1, 1, 1)

  if cell.run then
    GameTooltip:AddDoubleLine(BN.Tongue("This run"), "+" .. BN.Number(life), 0.85, 0.8, 0.88, 1, 1, 1)
  end

  -- what comes on top of every ash
  if cell[1] == "ash" then
    local more, sum = BN.Medals.Server(), BN.Medals.Sum()

    if more then
      GameTooltip:AddDoubleLine(BN.Tongue("On top of all ashes"), format("+%d%%", more), 0.85, 0.8, 0.88, 1, 1, 1)
    end

    if sum.got > 0 then
      GameTooltip:AddDoubleLine(BN.Tongue("From achievements"), BN.Speak("+%d%% of +%d%%", sum.got, sum.most), 0.85, 0.8, 0.88, 1, 1, 1)
    end
  end

  -- what a prestige would make of them
  if cell[1] == "shard" and have and BN.Mint.Known() then
    local done = BN.Mint.Done()

    GameTooltip:AddDoubleLine(BN.Tongue("Soul Essence at your next prestige"), BN.Number((BN.Mint.Brings(done, have))), 0.85, 0.8, 0.88, unpack(COLORS.essence))

    if life > 0 then
      GameTooltip:AddDoubleLine(BN.Tongue("With this life's shards"), BN.Number((BN.Mint.Brings(done, have + life))), 0.85, 0.8, 0.88, unpack(COLORS.essence))
    end
  end

  GameTooltip:AddLine(BN.Tongue(cell.tip), 1, 1, 1, 1)

  if life > 0 then
    GameTooltip:AddLine(BN.Tongue("What this life has brought can be spent after an offering to a Spirit Healer, or when the life is over."), 0.85, 0.8, 0.88, 1)
  end

  GameTooltip:AddLine(" ")
end

-- the same for the line of MooUI. Returns whether there's something to say about it.
function Purse.Explain(name)
  for _, cell in ipairs(CELLS) do
    if cell[1] == name and not SAYS[name] then
      Explain(cell)

      return true
    end
  end

  return false
end

local function Tip(self)
  local cell = self.cell

  GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")

  if SAYS[cell[1]] then
    local title, words = SAYS[cell[1]][2]()

    GameTooltip:AddLine(title, unpack(COLORS[cell[1]]))
    GameTooltip:AddLine(words, 1, 1, 1, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(BN.Tongue("Drag: moves the bar. Right-click: more."), 0.62, 0.57, 0.66)

    return GameTooltip:Show()
  end

  Explain(cell)
  GameTooltip:AddLine(BN.Tongue(cell.page[1] == "ash" and "Click: the skill tree. Drag: moves the bar. Right-click: more." or "Click: My Echoes. Drag: moves the bar. Right-click: more."), 0.5, 0.84, 1, 1)
  GameTooltip:Show()
end

-- Where its upper left corner is, on the screen. It begins below the bar with the modules, at the right of Moophisto's horn.
local function Seat()
  -- it's at your mouse right now, and new numbers don't take it away from there
  if UI.Moving(bar) then
    return
  end

  local at, k = BN.Place("purse"), MooSize.K(bar)
  local x = type(at) == "table" and tonumber(at[1]) or UIParent:GetWidth() / 2 - 120
  local y = type(at) == "table" and tonumber(at[2]) or math.min(UIParent:GetHeight() - 47, (BN.Modules.Low() or UIParent:GetHeight()) - 3)

  x, y = MooSize.Inside(x, y)
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, y / k)
end

-- the bar with the modules has another size
function Purse.Seat()
  if bar and type(BN.Place("purse")) ~= "table" then
    Seat()
  end
end

local function Draw()
  local up, at, wide, count = BN.opt.purseup, 0, 0, 0
  local changed = bar.up ~= up or bar.scale ~= BN.opt.barsize

  for _, cell in ipairs(bar.cells) do
    local name = cell.cell[1]
    local on = not cell.cell.opt or BN.opt[cell.cell.opt]
    local says = SAYS[name]
    local have, life = not says and Purse.Amount(name) or nil, not says and BN.opt.purselife and Purse.Life(name) or 0
    -- The pictures tell them apart, so what you can spend is simply white
    local text = says and (on and says[1]() or "") or BN.Short(have or 0) .. (life > 0 and Soft(" +" .. BN.Short(life)) or "")

    -- what nobody has said yet is left out, with its picture, until somebody does
    on = on and (says and text ~= "" or not says and have ~= nil) or false

    if cell.text ~= text or cell.on ~= on then
      cell.text, cell.on, changed = text, on, true
      cell.words:SetText(text)
      cell.wide = ICON + 4 + ceil(cell.words:GetStringWidth()) + 2
    end
  end

  if not changed then
    return
  end

  bar.up, bar.scale = up, BN.opt.barsize
  bar:SetScale(BN.opt.barsize / 100)

  for _, cell in ipairs(bar.cells) do
    UI.Show(cell, cell.on)

    if cell.on then
      cell:SetWidth(cell.wide)
      cell:ClearAllPoints()
      cell:SetPoint("TOPLEFT", up and EDGE or EDGE + at, up and -EDGE - count * UP or -4)
      at, wide, count = at + cell.wide + SPACE, max(wide, cell.wide), count + 1
    end
  end

  bar:SetAlpha(count > 0 and 1 or 0)
  bar:SetWidth(2 * EDGE + (up and wide or max(1, at - SPACE)))
  bar:SetHeight(up and 2 * EDGE + count * UP - UP + ICON or HIGH)
  Seat()
end

-- what a right-click offers
local function Menu(owner)
  local lines = {
    { "purseup", BN.opt.purseup and "Lay it down" or "Stand it upright", "The numbers next to each other, or one below the other." },
    { "purselife", BN.opt.purselife and "Hide what this life has brought" or "Show what this life has brought", "The paler numbers with a plus. They can be spent after an offering, or when the life is over." },
    { "purseartisan", BN.opt.purseartisan and "Hide Artisan Souls" or "Show Artisan Souls, too", "They come from the call board's crafting contracts." },
    { "pursetorment", BN.opt.pursetorment and "Hide your Torment" or "Show your Torment, too", "A click on it opens the list with all levels." },
    { "pursesiege", BN.opt.pursesiege and "Hide Wintergrasp" or "Show Wintergrasp, too", "How long until the next battle. A click on it says who signs you up." },
    { "norun", BN.opt.norun and "Show Ebonhold's Torment window" or "Hide Ebonhold's Torment window", "The small one with your Torment, your ashes and your shards. This bar has all of that, too." },
    { "purse", "Hide the bar", "/bull purse brings it back, or the settings." },
  }
  -- while Moophisto's own panel is there, Ebonhold's is away already, and the cog there has the way back
  if BN.RunPanel and BN.RunPanel.Wanted() then
    for i = #lines, 1, -1 do if lines[i][1] == "norun" then table.remove(lines, i) end end
  end
  UI.Menu(owner, lines, nil, 170)
end

local function Build()
  bar = MooSkin.Night(CreateFrame("Frame", "BullNecessitiesPurse", UIParent))
  bar:SetFrameStrata("MEDIUM")
  bar:SetWidth(200)
  bar:SetHeight(HIGH)
  bar:SetMovable(true)
  bar:SetClampedToScreen(true)
  bar:EnableMouse(true)
  bar:RegisterForDrag("LeftButton")
  MooSkin.Fill(UI.Soft(bar, nil, 8), "ground", 0.92)
  UI.Edge(bar)
  bar.cells = {}

  local function Grab()
    GameTooltip:Hide()
    bar.moving = true
    bar:StartMoving()
  end

  local function LetGo()
    bar.moving = nil
    bar:StopMovingOrSizing()

    local left, _, _, top = MooSize.Rect(bar)

    if left then
      BN.SetPlace("purse", { BN.Round(left), BN.Round(top) })
    end

    Seat()
  end

  bar:SetScript("OnDragStart", Grab)
  bar:SetScript("OnDragStop", LetGo)
  bar:SetScript("OnHide", function(self)
    if self.moving then
      LetGo()
    end
  end)
  bar:SetScript("OnMouseUp", function(self, which)
    if which == "RightButton" then
      Menu(self)
    end
  end)

  -- the list under it asks for this
  function bar.set(name)
    if name == "purse" then
      Purse.Set(false)
      BN.Say("The bar with your ashes, shards, orbs and essence is hidden. /bull purse brings it back, or the settings.")
    else
      BN.opt[name] = not BN.opt[name]

      if name == "norun" then
        BN.HideRunWindow(BN.opt.norun)
      end
    end

    BN.Changed()
  end

  for index, one in ipairs(CELLS) do
    local cell = CreateFrame("Button", nil, bar)

    cell.cell = one
    cell:SetHeight(ICON)
    cell:SetWidth(60)
    MooSkin.Fill(UI.Soft(cell, "HIGHLIGHT", 5, 0, -5, -2), "veil")
    cell.icon = UI.Icon(cell, 0, 0, ICON)
    cell.icon:SetTexture((find(one[3], "\\", 1, true) and "" or ICONS) .. one[3])
    cell.words = UI.Line(cell, "GameFontHighlightSmall", ICON + 4, -2, 0)
    cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    UI.Hold(cell, bar)
    cell:SetScript("OnClick", function(self, which)
      GameTooltip:Hide()

      if which == "RightButton" then
        Menu(bar)
      else
        Open(self.cell, self)
      end
    end)
    cell:SetScript("OnEnter", Tip)
    cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar.cells[index] = cell
  end
end

function Purse.Set(on)
  BN.opt.purse = on and true or false
  BN.Changed()
end

local function Refresh()
  if BN.opt.purse and not bar then
    Build()
  end

  if bar then
    -- for somebody new it comes with the first ashes, see School.lua
    UI.Show(bar, BN.opt.purse and not BN.School.Holds("purse") and not (BN.MooUI and BN.MooUI.Alone()))

    if BN.opt.purse then
      Draw()
    end
  end
end

BN.Start(function()
  local born = GetTime()

  BN.View(Refresh)
  BN.Every(2, function()
    if not BN.opt.purse then
      return
    end

    -- Ebonhold only asks the server for it when its tree opens for the first time
    if not asked and not told.ash and not Tree.Ready() and GetTime() - born > 8 then
      asked = true
      BN.Call(type(_G.ProjectEbonhold) == "table" and _G.ProjectEbonhold.RequestLoadoutFromServer)
    end

    Refresh()
  end)

  -- whoever knows the addon already hears once that this is new
  if not BN.db.knowsPurse then
    BN.db.knowsPurse = true

    if not BN.opt.first and BN.opt.purse then
      BN.Say("New: a small bar with your ashes, shards, orbs and essence. Drag it anywhere, and right-click it for more.")
    end
  end
end)
