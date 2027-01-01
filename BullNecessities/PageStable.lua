-- The page Moo's Stable: mounts and companions, each with a picture that turns and the place where it comes from, and the third tab is the prestige. What it knows is in Stable.lua and PagePrestige.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Stable = BN.UI, BN.Stable
local floor = math.floor
local format = string.format

local WIDE, HIGH = BN.WIDE, 422
local TOP = 34                          -- where the page below the tabs begins
local LIST, ROWS, ROW = 376, 12, 27     -- the list: how wide it is, how many rows, and how high one is
local BOX = WIDE - LIST - 10            -- the box at the right
local SHOE = 27                         -- the horseshoe among the simple icons: that's how one marks those that one likes
local TABS = { { "mounts", "Mounts", 138 }, { "pets", "Companions", 138 }, { "prestige", "Prestige", 116 } }
local WHICH = { { "mine", "Mine", 50 }, { "missing", "Missing", 60 }, { "all", "All", 36 } }
local WAYS = { { "fly", "Flying", 56 }, { "walk", "Ground", 56 } }
local SKY, GROUND = "|cff7fc4f0", "|cffc9a877" -- the colors for one that flies, and for one that only runs

local tab = "mounts"
local which, way, words = { mounts = "mine", pets = "mine" }, "all", ""
local picked = {}                       -- kind -> the one that's shown at the right
local part = {}

local function Pets()
  return tab == "pets"
end

-- the one at the right: the one that was clicked, or the one that's here, or the first one of the list
local function Shown(list)
  local first

  for _, one in ipairs(list) do
    if one.id == picked[tab] then
      return one
    end

    first = not first and one.on and one or first
  end

  return first or list[1]
end

-- the picture: it turns by itself, and one can turn it with the mouse
local function Model(parent, x, y, wide, high)
  local model = CreateFrame("PlayerModel", nil, parent)

  model:SetPoint("TOPLEFT", x, y)
  model:SetWidth(wide)
  model:SetHeight(high)
  model.facing = 0.6
  model:EnableMouse(true)
  model:SetScript("OnMouseDown", function(self) self.from = GetCursorPosition() end)
  model:SetScript("OnMouseUp", function(self) self.from = nil end)
  model:SetScript("OnUpdate", function(self, elapsed)
    if self.from then
      local now = GetCursorPosition()

      self.facing, self.from = self.facing + (now - self.from) * 0.012, now
    else
      self.facing = self.facing + elapsed * 0.35
    end

    self:SetFacing(self.facing)
  end)

  function model:Put(creature)
    if self.creature ~= creature then
      self.creature = creature
      self:ClearModel()

      if creature then
        self:SetCreature(creature)
      end
    end
  end

  -- a window that was closed forgets what stood in it
  model:SetScript("OnShow", function(self)
    local creature = self.creature

    self.creature = nil
    self:Put(creature)
  end)

  return model
end

local function Build(frame)
  part.tabs = UI.Choice(frame, 0, 0, TABS, function() return tab end, function(value)
    tab = value
    BN.opt.stabletab = value

    if value == "prestige" then
      BN.Prestige.Show(part.prestige)
    end
  end, 24, true)

  part.herd = CreateFrame("Frame", nil, frame)
  part.herd:SetPoint("TOPLEFT", 0, -TOP)
  part.herd:SetWidth(WIDE)
  part.herd:SetHeight(HIGH - TOP)
  part.prestige = CreateFrame("Frame", nil, frame)
  part.prestige:SetPoint("TOPLEFT", 0, -TOP)
  part.prestige:SetWidth(WIDE)
  part.prestige:SetHeight(HIGH - TOP)

  part.theirs = UI.Button(frame, "Ebonhold's window", WIDE - 130, 0, 130, function() BN.Switch.Theirs("stable") end, "quiet", 24)
  part.dex = UI.Button(frame, "Moodex", WIDE - 236, 0, 100, function() BN.OpenPage("moodex") end, "quiet", 24)
  UI.Tip(part.dex, "Moodex", "Every mount that there is with its picture, and how to get it.")

  local herd = part.herd

  part.which = UI.Choice(herd, 0, 0, WHICH, function() return which[tab] end, function(value) which[tab] = value end, 22)
  -- a second click on the same one shows both again
  part.ways = UI.Choice(herd, 164, 0, WAYS, function() return way end, function(value) way = way ~= value and value or "all" end, 22)

  for index, button in ipairs(part.ways.buttons) do
    UI.Tip(button, index == 1 and "Only those that fly" or "Only those that run", "\"Any mount\" takes one of them, too. A second click shows all of them again.")
  end

  part.search = UI.Input(herd, 290, 0, 86, 30, "Search", function(text) words = text BN.Changed() end)
  part.list = UI.List(herd, 0, -28, LIST, ROWS, ROW, function(row)
    row.icon = UI.Icon(row, 5, -3, 21)
    row.name = UI.Line(row, "GameFontHighlightSmall", 33, -8, 214)
    row.state = UI.Line(row, "GameFontHighlightSmall", 236, -8, 96, "RIGHT")
    row.like = CreateFrame("Button", nil, row)
    row.like:SetPoint("TOPLEFT", 338, -3)
    row.like:SetWidth(21)
    row.like:SetHeight(21)
    row.like.art = UI.Flat(row.like, SHOE, 1, -1, 19, "ARTWORK")
    row.like:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      Stable.Like(row.item)
    end)
    UI.Tip(row.like, "I like this one", "The random button and the macro only take those that have a horseshoe. Without any they take all that you have.")
    row:RegisterForDrag("LeftButton")
    row:SetScript("OnDragStart", function(self)
      if self.item and self.item.index then
        Stable.Take(self.item)
      end
    end)
  end, function(row, item)
    local like = Stable.Likes(item)

    row.icon:SetTexture(item.icon)
    row.icon:SetDesaturated(not item.index)
    row.icon:SetAlpha(item.index and 1 or 0.6)
    BN.Verbatim(row.name, item.name)
    row.name:SetTextColor(item.index and 1 or 0.6, item.index and 0.95 or 0.56, item.index and 0.88 or 0.62)
    local flies = item.kind == "mounts" and Stable.Airs(item)

    row.state:SetText(item.on and UI.GREEN .. BN.Tongue(item.kind == "mounts" and "you're on it" or "with you") .. "|r" or item.kind == "mounts" and (not item.index and UI.GREY or flies and SKY or GROUND)
      .. BN.Tongue(flies and "flies" or "ground") .. "|r" or not item.index and UI.GREY .. BN.Tongue("not yours yet") .. "|r" or "")
    UI.Show(row.like, item.index)
    row.like.art:SetVertexColor(like and 1 or 0.42, like and 0.78 or 0.36, like and 0.3 or 0.44)
  end, function(item, button)
    -- a second click on the same one calls it
    if item.index and (button == "RightButton" or picked[tab] == item.id and GetTime() - (part.clicked or -9) < 0.5) then
      Stable.Call(item)
    end

    picked[tab], part.clicked = item.id, GetTime()
  end)

  local y = -34 - ROWS * ROW

  part.random = UI.Button(herd, "", 0, y, 170, function()
    if Pets() then
      Stable.Pet()
    else
      Stable.Ride(way ~= "all" and way or nil)
    end
  end, "main", 28)
  UI.Tip(part.random, function() return Pets() and "Any companion" or "Any mount" end, function()
    return Pets() and "One of those with a horseshoe, or any of yours when none has one." or way == "all" and "One of those with a horseshoe, or any of yours when none has one. Where you can fly it's always one that "
      .. "flies, and everywhere else one that runs." or way == "fly" and "Only one that flies, because that's what you've picked above." or "Only one that runs, because that's what you've picked above."
  end)
  part.macro = UI.Button(herd, "As a macro", 178, y, 100, function() Stable.Macro(tab) end, "plain", 28)
  UI.Tip(part.macro, "As a macro", function()
    return BN.Speak("Puts it on your cursor: drop it on an action bar. %s does the same.", Pets() and "/bull pet" or "/bull mount") .. (Pets() and "" or " " .. BN.Tongue("Where you can fly it's always one that flies."))
  end)
  part.count = UI.Line(herd, "GameFontHighlightSmall", 286, y - 9, 90, "RIGHT")
  part.count:SetTextColor(0.72, 0.67, 0.74)
  part.along = UI.Tick(herd, "One comes along by itself", LIST + 14, y - 5, BOX - 14, function(on) BN.opt.petalong = on end)
  UI.Tip(part.along, "One comes along by itself", "When no companion is with you, one of those with a horseshoe comes after a few seconds. Never in a fight, on a mount, while you eat or while you're hidden.")
  part.down = UI.Tick(herd, "A skill gets me down in the air, too", LIST + 14, y - 5, BOX - 14, function(on) Stable.GetDown(on) end)
  UI.Tip(part.down, "A skill gets me down in the air, too", "Press a skill or click it on a bar: you're off your mount, and it's done at once. You fall from where you are then, so stay close to the ground with it. On the ground it's always like that.")

  local box = UI.Box(herd, LIST + 10, 0, BOX, 28 + ROWS * ROW, 0.85, 0.4)

  part.box = box
  part.model = Model(box, 6, -6, BOX - 12, 168)
  part.wing = UI.Line(box, "GameFontHighlightSmall", 12, -10, BOX - 24)
  part.icon = UI.Icon(box, 12, -178, 26)
  part.name = UI.Label(box, "GameFontNormal", 46, -184, BOX - 58)
  part.name:SetTextColor(1, 0.83, 0.45)
  part.source = UI.Label(box, "GameFontHighlightSmall", 12, -212, BOX - 24)
  part.about = UI.Label(box, "GameFontHighlightSmall", 12, -212, BOX - 24)
  part.about:SetTextColor(0.62, 0.57, 0.64)
  part.about:ClearAllPoints()
  part.about:SetPoint("TOPLEFT", part.source, "BOTTOMLEFT", 0, -7)
  part.go = UI.Button(box, "", 12, -(28 + ROWS * ROW) + 36, BOX - 24, function()
    if part.one then
      Stable.Call(part.one)
    end
  end, "plain", 26)
  part.empty = UI.Label(box, "GameFontHighlightSmall", 14, -80, BOX - 28, "CENTER")
  part.empty:SetTextColor(0.7, 0.65, 0.72)
end

local EMPTY = { mine = { mounts = "You don't have a mount yet.", pets = "You don't have a companion yet." }, missing = { mounts = "Nothing is missing here.", pets = "Nothing is missing here." },
  all = { mounts = "Nothing here.", pets = "Nothing here." } }

local function Refresh()
  part.tabs:Refresh()

  for index, one in ipairs(TABS) do
    if one[1] ~= "prestige" then
      local have, all = Stable.Count(one[1])

      part.tabs.buttons[index]:Words(all > have and BN.Speak("%s: %d of %d", BN.Tongue(one[2]), have, all) or format("%s: %d", BN.Tongue(one[2]), have))
    end
  end

  UI.Show(part.herd, tab ~= "prestige")
  UI.Show(part.prestige, tab == "prestige")
  UI.Show(part.theirs, tab ~= "prestige")
  UI.Show(part.dex, tab == "mounts" and BN.HasPage("moodex"))

  if tab == "prestige" then
    -- it can be in Moo's Goals meanwhile, and comes back when that one is closed
    if not BN.Prestige.In(part.prestige) and not (BN.PageOpen("goals") and BN.Today.Side() == "prestige") then
      BN.Prestige.Show(part.prestige)
    end

    BN.Prestige.Refresh()
    return
  end

  local list = Stable.Find(tab, which[tab], way, words)
  local one = Shown(list)

  part.which:Refresh()
  part.ways:Refresh()
  part.ways:Show(not Pets())
  part.list.selected = one
  part.list:Set(list, words ~= "" and "Nothing has these words." or EMPTY[which[tab]][tab])
  part.count:SetText(BN.Speak("%d shown", #list))
  part.random:Words(Pets() and "Any companion" or IsMounted() and "Get down" or "Any mount")
  UI.Show(part.along, Pets())
  part.along:Set(BN.opt.petalong)
  UI.Show(part.down, tab == "mounts")
  part.down:Set(Stable.GetsDown())
  part.one = one
  UI.Show(part.model, one and one.creature)
  part.model:Put(one and one.creature)

  if one then
    BN.Verbatim(part.name, one.name)
  else
    part.name:SetText("")
  end

  part.wing:SetText(one and not Pets() and (Stable.Grounded(one) and UI.EMBER .. BN.Tongue("Doesn't fly on this continent") or Stable.Airs(one) and SKY .. BN.Tongue(one.walks and "Flies, and runs where one can't" or "Flies")
    or GROUND .. BN.Tongue("Ground mount")) .. "|r" or "")
  part.icon:SetTexture(one and one.icon)
  part.source:SetText(one and (one.source or one.about) or "")
  part.about:SetText(one and one.source and one.about or "")
  UI.Show(part.go, one)
  part.empty:SetText(one and "" or "Pick one at the left.")

  if one then
    part.go:Words(not one.index and "Not yours yet" or one.on and (Pets() and "Send it away" or "Get down") or Pets() and "Call it" or "Ride it")
    part.go:Usable(one.index)
  end

  BN.HeadLine("")
end

function Stable.Tab()
  return tab
end

-- opens it with something typed into the search already. kind: "mounts" or "pets"
function BN.SeekStable(kind, name)
  which[kind], way = "all", "all"
  BN.OpenPage("stable", kind)

  if part.search then
    part.search:Write(name)
    words = name
    BN.Changed()
  end
end

BN.Page({ name = "stable", title = "Moo's Stable", plain = "mounts, pets, prestige", moo = 18, hat = "stable", big = { WIDE + 28, HIGH + 58 },
  tip = "Your mounts and companions with a picture of each, where the missing ones come from, one button for any of those that you like, and your prestige.", build = Build, refresh = Refresh, at = function() return tab end,
  show = function(more)
    tab = (more == "mounts" or more == "pets" or more == "prestige") and more or part.opened and tab or BN.opt.stabletab or "mounts"
    part.opened = true

    if tab == "prestige" then
      BN.Prestige.Show(part.prestige)
    end
  end,
  parts = function()
    local herd = tab ~= "prestige"
    local parts = { tabs = part.tabs and part.tabs.buttons, list = herd and part.list or nil, which = herd and part.which and part.which.buttons or nil, ways = herd and not Pets() and part.ways and part.ways.buttons or nil, box = herd and part.box or nil, random = herd and
      part.random and { part.random, part.macro } or nil, along = Pets() and part.along or nil, like = herd and part.list and part.list.rows[1] and part.list.rows[1].like or nil }

    return herd and parts or setmetatable(parts, { __index = BN.Prestige.Parts() })
  end })
