-- MooUI at the bottom of the screen: one line with what counts on Ebonhold, the experience below the bars, the game's small menu buttons and bags in one place, and the small bull. A click on him opens the
-- quick menu: your favorite modules, a search for everything else, and what belongs to MooUI. So there's one button on the screen, and not twenty.

local _, BN = ...

local My, UI = BN.MooUI, BN.UI
local CreateFrame = CreateFrame         -- the game's own one, see UiCore.lua
local floor, max, min = math.floor, math.max, math.min
local format, gsub, sub = string.format, string.gsub, string.sub

-- What the line can show: { letter = its one in a layout, title, text() = what stands there, or nil when that isn't known, page = what a click opens, or click(frame), tip = words, a function that has some,
-- or the name of a currency that the purse knows everything about, and what the click does }

local GOLD, PALE, GREEN = "|cfff6c763", "|cffabb1bd", "|cff6fdca6"

local function Page(...)
  local where = { ... }

  return function() BN.OpenPage(where[1], where[2]) end
end

-- "284k ashes +12k": what can be spent, and what this life has brought so far
local function Money(currency, word)
  return function()
    local amount, life = BN.Purse.Amount(currency), BN.Purse.Life(currency)

    return amount and format("%s%s|r %s%s|r", GOLD, BN.Short(amount), PALE, BN.Tongue(word)) .. (life > 0 and format(" %s+%s|r", GREEN, BN.Short(life)) or "") or nil
  end
end

local function Free()
  local free = 0

  for bag = 0, 4 do
    local count, kind = GetContainerNumFreeSlots(bag)

    -- a quiver or a bag for herbs doesn't count
    free = free + ((kind or 0) == 0 and count or 0)
  end

  return free
end

-- the piece that's closest to breaking, in percent
local function Worn()
  local least = 1

  for slot = 1, 18 do
    local now, most = GetInventoryItemDurability(slot)

    if now and most and most > 0 then
      least = min(least, now / most)
    end
  end

  return floor(least * 100 + 0.5)
end

local ITEMS = {
  { "t", "Your Torment", function() return "|cffff8b5c" .. BN.Torment.Words() .. "|r" end, function(frame) BN.Torment.OpenList(frame) end, function() return BN.Torment.Tip() end },
  { "b", "Contract bonus", function()
    local bonus = BN.Healer.Bonus()

    return (bonus or 0) > 0 and format("%s+%d%%|r %s%s|r", GOLD, bonus, PALE, BN.Tongue("bonus")) or nil
  end, Page("level"), "What your contracts from a Spirit Healer add to everything that this life brings. It's gone when you die.", "Click: Moovelong." },
  { "a", "Soul Ashes", Money("ash", "ashes"), Page("ash", "soul"), { "ash" }, "Click: the skill tree." },
  { "s", "Soul Shards", Money("shard", "shards"), Page("ash", "soul"), { "shard" }, "Click: the skill tree." },
  { "o", "Orbs of Lost Memories", Money("orb", "orbs"), Page("echoes", "mine"), { "orb" }, "Click: My Echoes." },
  { "e", "Soul Essence", Money("essence", "essence"), Page("ash", "essence"), { "essence" }, "Click: the skill tree." },
  { "l", "Dungeons left this hour", function()
    local count, most, wait = BN.Hour.Clock()

    if not count then
      return nil
    elseif wait and wait > 0 then
      return format("%s%s|r %s%s|r", PALE, BN.Tongue("next dungeon"), GOLD, BN.Clock(wait))
    end

    local left = max(0, most - count)

    return format("%s%s|r", GOLD, BN.Speak("%d left", left))
  end, function() BN.Countdown.Switch(not BN.Countdown.Shown()) end, "At level 80 your account can go into ten dungeons an hour. When they're used up, this counts down until the next one lets you in.",
    "Click: the timer with all ten, on your screen." },
  { "u", "Echoes of your build", function()
    local build = BN.Build()
    local progress = build and BN.Echoes.Progress(build)

    return progress and format("%s%d/%d|r %s%s|r", GOLD, progress.have, progress.want, PALE, BN.Tongue("Echoes")) or nil
  end, Page("tomes"), "How many of them you have, and how many your build wants.", "Click: your build." },
  { "m", "Your damage per second", function()
    local mine = BN.Meter.Mine(BN.Meter.Now() or BN.Meter.Runs()) or 0

    return format("%s%s|r %sDPS|r", GOLD, BN.Short(floor(mine + 0.5)), PALE)
  end, Page("meter"), "In this fight, or in the last one.", "Click: Moo's Meter." },
  { "f", "Room in your bags", function()
    local free = Free()

    return format("%s%d|r %s%s|r", free < 5 and "|cffff6a4d" or GOLD, free, PALE, BN.Tongue(free == 1 and "bag slot" or "bag slots"))
  end, function() OpenAllBags() end, nil, "Click: your bags." },
  { "g", "Gold", function() return format("%s%s|r %sg|r", GOLD, BN.Number(floor(GetMoney() / 10000)), PALE) end, function() OpenAllBags() end, nil, "Click: your bags." },
  { "d", "How worn your gear is", function()
    local worn = Worn()

    return format("%s%d%%|r %s%s|r", worn < 25 and "|cffff6a4d" or GOLD, worn, PALE, BN.Tongue("gear"))
  end, nil, "How whole the piece is that's closest to breaking." },
  { "p", "Frames per second and ping", function()
    local _, _, late = GetNetStats()

    return format("%s%d|r %sfps|r %s%d|r %sms|r", GOLD, floor(GetFramerate() + 0.5), PALE, GOLD, late or 0, PALE)
  end },
  { "c", "The server's clock", function() return GOLD .. format("%d:%02d", GetGameTime()) .. "|r" end },
}

My.ITEMS = ITEMS

local WHO = {}

for _, item in ipairs(ITEMS) do
  WHO[item[1]] = item
end

-- The line itself

local BULL, ROOM = 28, 13                -- the small bull, and the room between two numbers
local TICKET = 16                        -- the signs for GM tickets and for the dungeon finder
local line

local function Text(index)
  local text = CreateFrame("Button", nil, line)

  text:SetHeight(line:GetHeight())
  text.words = My.Words(text, 11, "CENTER", true)
  text.words:SetPoint("CENTER", 0, 0)

  -- what does something when one clicks on it lights up
  local lit = text:CreateTexture(nil, "HIGHLIGHT")

  lit:SetAllPoints()
  MooSkin.Fill(lit, "veil", 0.1)
  text:SetScript("OnClick", function(self)
    local run = self.item and self.item[4]

    if run then
      BN.Safe(run, self)
    end
  end)
  text:SetScript("OnEnter", function(self)
    local tip, click = self.item[5], self.item[6]

    GameTooltip:SetOwner(self, "ANCHOR_TOP")

    if type(tip) == "table" then
      BN.Purse.Explain(tip[1])
    else
      tip = type(tip) == "function" and tip() or tip
      GameTooltip:AddLine(BN.Tongue(self.item[2]), 1, 0.82, 0.4)

      if tip then
        GameTooltip:AddLine(BN.Tongue(tip), 0.93, 0.9, 0.86, true)
      end
    end

    if click then
      GameTooltip:AddLine(BN.Tongue(click), 0.5, 0.84, 1, true)
    end

    GameTooltip:Show()
  end)
  text:SetScript("OnLeave", function() GameTooltip:Hide() end)
  line.texts[index] = text

  return text
end

local function Say()
  if not line then
    return
  end

  local menu = BN.Tongue("Menu")

  if line.menu ~= menu then
    line.menu = menu
    line.bull.words:SetText(menu)
    line.head = BULL + floor(line.bull.words:GetStringWidth() + 0.5) + 9
    line.bull:SetWidth(line.head - 2)
    line.ticket:SetPoint("LEFT", line.head, 0)
    line.finder:SetPoint("LEFT", line.head + TICKET + 5, 0)
    line.head = line.head + 2 * TICKET + 9
  end

  local wanted, at, count = My.Layout().line or "", line.head, 0

  for index = 1, #wanted do
    local item = WHO[sub(wanted, index, index)]
    local ok, words = pcall(item and item[3] or type, "")

    if item and ok and type(words) == "string" then
      count = count + 1

      local text = line.texts[count] or Text(count)

      text.item = item

      if text.says ~= words then
        text.says = words
        text.words:SetText(words)
      end

      local wide = max(20, floor(text.words:GetStringWidth() + 0.5))

      text:SetWidth(wide + ROOM)
      text:ClearAllPoints()
      text:SetPoint("LEFT", at, 0)
      text:Show()
      at = at + wide + ROOM
    end
  end

  for index = count + 1, #line.texts do
    line.texts[index]:Hide()
  end

  if line.wide ~= at + 6 then
    line.wide = at + 6
    line:SetWidth(line.wide)

    local frame = My.Frame("line")

    if frame then
      frame:SetWidth(line.wide)
    end
  end
end

-- The game's sign for GM tickets, next to the bull. The button that leads to one hides with the game's menu, and here it's always there: gray without a ticket, in its colors with one.
-- Ebonhold has its own help window behind the game's button for help, and the game knows what to show of a ticket that's open. So both get the click themselves.

local ticket                            -- nil, "open" or "answer"

local function PaintTicket()
  local sign = line and line.ticket

  if sign then
    sign.art:SetDesaturated(not ticket)
    sign.art:SetAlpha(ticket and 1 or 0.6)
    UI.Show(sign.ring, ticket == "answer")
  end
end

local function TicketClick()
  local button = ticket and _G.TicketStatusFrameButton or _G.HelpMicroButton

  GameTooltip:Hide()

  if button then
    button:Click()
  elseif type(_G.ToggleHelpFrame) == "function" then
    ToggleHelpFrame()
  end
end

local function TicketTip(self)
  local wait = ticket == "open" and _G.TicketStatusTime

  wait = wait and wait:IsShown() and wait:GetText()
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(BN.Tongue("GM ticket"), 1, 0.82, 0.4)
  GameTooltip:AddLine(BN.Tongue(ticket == "answer" and "A GM has answered you." or ticket and "Your ticket is open." or "You have no open ticket."), 0.93, 0.9, 0.86, true)

  -- the game's own words for how long it takes
  if wait and wait ~= "" then
    GameTooltip:AddLine(wait, 0.93, 0.9, 0.86, true)
  end

  GameTooltip:AddLine(BN.Tongue(ticket == "answer" and "Click: read the answer." or ticket and "Click: change or close your ticket." or "Click: Ebonhold's help, where you can write to a GM."), 0.5, 0.84, 1, true)
  GameTooltip:Show()
end

BN.On("UPDATE_TICKET", function(category)
  ticket = category and category ~= "" and category ~= 0 and category ~= "0" and "open" or nil
  PaintTicket()
end)

BN.On("GMRESPONSE_RECEIVED", function()
  ticket = "answer"
  PaintTicket()
end)

-- The dungeon finder's eye, next to it, because that button hides with the game's menu, too. Gray while nothing is going on, green and looking around while it searches, with a golden light when a group
-- is ready. The game's own eye at the minimap stays where it is. Its menu (leave the queue, teleport) only works from there: the game doesn't take those from an addon.

local LOOKS_FOR = { queued = true, rolecheck = true, listed = true }
local FRAMES, WINK = 29, 0.1             -- the pictures of the eye, eight in a row of 512 x 256, and how long each of them is there

local function Eye(sign, frame)
  local left, top = (frame - 1) % 8 / 8, floor((frame - 1) / 8) / 4

  sign.frame = frame
  sign.art:SetTexCoord(left, left + 1 / 8, top, top + 1 / 4)
end

local function LookAround(sign, elapsed)
  sign.since = (sign.since or 0) + elapsed

  if sign.since >= WINK then
    sign.since = 0
    Eye(sign, sign.frame % FRAMES + 1)
  end
end

local function PaintFinder()
  local sign = line and line.finder

  if sign then
    local mode = GetLFGMode()

    sign.art:SetDesaturated(not mode)
    sign.art:SetAlpha(mode and 1 or 0.6)
    UI.Show(sign.ring, mode == "proposal")

    if LOOKS_FOR[mode or ""] then
      sign:SetScript("OnUpdate", LookAround)
    else
      sign:SetScript("OnUpdate", nil)
      Eye(sign, 1)
    end
  end
end

local function FinderClick()
  GameTooltip:Hide()

  -- the question of a group that's ready comes back, when it has been closed
  if GetLFGMode() == "proposal" and _G.MiniMapLFGFrame then
    _G.MiniMapLFGFrame:Click("LeftButton")
  elseif _G.LFDMicroButton then
    _G.LFDMicroButton:Click()
  elseif type(_G.ToggleLFDParentFrame) == "function" then
    ToggleLFDParentFrame()
  end
end

local STATE = {
  queued = "You're in the queue.", proposal = "A group is ready for you.", rolecheck = "Your group is choosing its roles.", listed = "You're on the list of the raid browser.",
  lfgparty = "You're in a group of the dungeon finder.", abandonedInDungeon = "You're in a group of the dungeon finder.",
}

local function FinderTip(self)
  local mode = GetLFGMode()
  local since = mode == "queued" and type(_G.GetLFGQueueStats) == "function" and select(13, _G.GetLFGQueueStats())

  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  GameTooltip:AddLine(BN.Tongue("The dungeon finder"), 1, 0.82, 0.4)
  GameTooltip:AddLine(BN.Tongue(STATE[mode or ""] or "You aren't in the queue."), 0.93, 0.9, 0.86, true)

  if type(since) == "number" and since > 0 then
    GameTooltip:AddDoubleLine(BN.Tongue("Waiting for"), BN.Clock(max(0, GetTime() - since)), 0.93, 0.9, 0.86, 1, 0.82, 0.4)
  end

  GameTooltip:AddLine(BN.Tongue(mode == "proposal" and "Click: the question whether you go in." or "Click: open or close it."), 0.5, 0.84, 1, true)

  if mode and mode ~= "rolecheck" then
    GameTooltip:AddLine(BN.Tongue("Right-click the eye at the minimap to leave the queue or to teleport."), 0.62, 0.57, 0.66, true)
  end

  GameTooltip:Show()
end

for _, event in ipairs({ "LFG_UPDATE", "LFG_ROLE_CHECK_UPDATE", "LFG_PROPOSAL_UPDATE", "LFG_PROPOSAL_SHOW", "LFG_PROPOSAL_FAILED", "LFG_PROPOSAL_SUCCEEDED", "PARTY_MEMBERS_CHANGED", "PLAYER_ENTERING_WORLD" }) do
  BN.On(event, PaintFinder)
end

-- Does the line have the screen to itself? Then the small bar with the modules and the purse aren't there, because all of that is in here, one click away.
function My.Alone()
  return line ~= nil and BN.opt.mooalone and My.Built() and not My.At("line").off and My.Frame("line"):IsShown() and true or false
end

-- The quick menu

local STARS = { "tomes", "level", "routes", "belt", "farm", "tree", "goals", "panel" }
local COLUMNS, CELL, TALL, MOST = 4, 104, 74, 12
local quick

local function Stars()
  local stars = BN.db.mooquick

  if type(stars) ~= "table" then
    stars = {}

    for index, name in ipairs(STARS) do
      stars[index] = name
    end

    BN.db.mooquick = stars
  end

  return stars
end

-- a module by its name, when it's on
local function Module(name)
  for _, page in ipairs(BN.AllPages()) do
    if page.name == name and BN.Switch.On(name) then
      return page
    end
  end
end

local function Has(name)
  for index, one in ipairs(Stars()) do
    if one == name then
      return index
    end
  end
end

local function Paint()
  local list = {}

  if quick.all then
    for _, page in ipairs(BN.AllPages()) do
      if page.moo and page.title and BN.Switch.On(page.name) then
        list[#list + 1] = page
      end
    end
  else
    for _, name in ipairs(Stars()) do
      local page = Module(name)

      if page and page.moo then
        list[#list + 1] = page
      end
    end
  end

  local count = quick.all and #list or min(MOST, #list)
  local columns = quick.all and 6 or COLUMNS

  for index = 1, count do
    local cell = quick.cells[index]

    if not cell then
      cell = CreateFrame("Button", nil, quick)
      cell:SetWidth(CELL - 4)
      cell:SetHeight(TALL - 4)
      UI.Row(cell, "HIGHLIGHT", TALL - 4, "veil", 0.1)
      cell.art = UI.Moo(cell, 1, (CELL - 4 - 34) / 2, -3, 34)
      cell.words = UI.Line(cell, "GameFontHighlight", 1, -38, CELL - 6, "CENTER")
      cell.plain = UI.Line(cell, "GameFontHighlightSmall", 1, -53, CELL - 6, "CENTER")
      MooSkin.Ink(cell.plain, "soft")
      cell.star = cell:CreateTexture(nil, "OVERLAY")
      cell.star:SetTexture(BN.ART .. "Star")
      MooSkin.Fill(cell.star, "goldink")
      cell.star:SetWidth(12)
      cell.star:SetHeight(12)
      cell.star:SetPoint("TOPRIGHT", -6, -5)
      cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      cell:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
          local at = Has(self.page.name)

          if at then
            table.remove(Stars(), at)
          elseif #Stars() < MOST then
            table.insert(Stars(), self.page.name)
          end

          Paint()
        else
          quick:Hide()
          BN.OpenPage(self.page.name)
        end
      end)
      cell:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(BN.Tongue(self.page.title), 1, 0.82, 0.4)
        GameTooltip:AddLine(BN.Tongue(self.page.plain or self.page.name == "panel" and "auctions, mail" or ""), 0.93, 0.9, 0.86, true)
        GameTooltip:AddLine(BN.Tongue(Has(self.page.name) and "Right-click: not one of your favorites any more" or "Right-click: one of your favorites"), 0.62, 0.57, 0.66, true)
        GameTooltip:Show()
      end)
      cell:SetScript("OnLeave", function() GameTooltip:Hide() end)
      quick.cells[index] = cell
    end

    local page = list[index]

    cell.page = page
    UI.MooAt(cell.art, page.moo)
    cell.words:SetText(page.short or page.name == "panel" and "Tradesman Panel" or page.title)
    cell.plain:SetText(page.plain or page.name == "panel" and "auctions, mail" or "")
    UI.Show(cell.star, quick.all and Has(page.name))
    cell:ClearAllPoints()
    cell:SetPoint("TOPLEFT", 10 + (index - 1) % columns * CELL, -42 - floor((index - 1) / columns) * TALL)
    cell:Show()
  end

  for index = count + 1, #quick.cells do
    quick.cells[index]:Hide()
  end

  local rows = max(1, math.ceil(count / columns))

  quick:SetWidth(16 + columns * CELL)
  quick:SetHeight(42 + rows * TALL + 76)
  quick.search:SetWidth(columns * CELL - 4)

  -- the four buttons below: two next to each other, as wide as everything above them
  for index, button in ipairs({ quick.more, quick.move, quick.set, quick.keys }) do
    local half = floor((columns * CELL - 10) / 2)

    button:Wide(half, 22)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMLEFT", 10 + (index - 1) % 2 * (half + 6), index <= 2 and 52 or 26)
  end

  -- where the rest is, as long as it's still there
  local menu = My.Built() and My.At("menu")

  quick.note:SetText(BN.Tongue("Right-click: favorite or not.") .. (menu and not menu.off and menu.point == 9 and " " .. BN.Tongue("The game's menu and bags: lower right corner.") or ""))
  quick.note:SetWidth(columns * CELL - 4)

  quick.more:Words(quick.all and "Only your favorites" or "All modules")
end

function My.Quick(owner)
  if quick and quick:IsShown() then
    quick:Hide()

    return
  end

  if not quick then
    quick = MooSkin.Night(MooSize.Frame("Frame", "MooUIQuick", UIParent))
    quick:SetFrameStrata("DIALOG")
    quick:SetToplevel(true)
    quick:EnableMouse(true)
    quick:SetClampedToScreen(true)
    quick:Hide()
    MooSkin.Fill(UI.Soft(quick, nil, 10), "ground")
    UI.Edge(quick, 0.8)
    UI.Escape("MooUIQuick")
    quick.cells = {}
    -- whatever isn't one of the favorites is found by its name
    quick.search = UI.Input(quick, 10, -10, COLUMNS * CELL - 4, 40, "Find anything", nil, function(text)
      quick:Hide()
      BN.Seek.Open(text)
    end)
    quick.more = UI.Button(quick, "All modules", 10, 0, 122, function()
      quick.all = not quick.all
      Paint()
    end, "quiet", 22)
    quick.move = UI.Button(quick, "Move things", 0, 0, 122, function()
      quick:Hide()
      My.Move(true)
    end, "quiet", 22)
    quick.set = UI.Button(quick, "Layouts", 0, 0, 122, function()
      quick:Hide()
      BN.OpenPage("mooui")
    end, "quiet", 22)
    quick.keys = UI.Button(quick, "Set keys", 0, 0, 122, function()
      quick:Hide()
      BN.Safe(My.Keys)
    end, "quiet", 22)
    quick.note = UI.Line(quick, "GameFontHighlightSmall", 12, 0, 300)
    quick.note:ClearAllPoints()
    quick.note:SetPoint("BOTTOMLEFT", 12, 8)
    MooSkin.Ink(quick.note, "soft")
  end

  Paint()
  My.Sized(quick)
  quick:ClearAllPoints()

  if owner then
    quick:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 6)
  else
    quick:SetPoint("CENTER")
  end

  quick:Show()
  quick:Raise()
end

-- the game's own window for keys
function My.Keys()
  if type(KeyBindingFrame_LoadUI) == "function" then
    KeyBindingFrame_LoadUI()
  end

  if _G.KeyBindingFrame then
    ShowUIPanel(_G.KeyBindingFrame)
  end
end

My.Piece({ id = "line", letter = "y", title = "Info line", group = "bars",
  tip = "The small bull with the menu, the signs for GM tickets and for the dungeon finder, and next to them what you tick below.",
  wide = 560, high = 20, make = function(piece, frame)
  line = MooSkin.Dress(MooSkin.Night(CreateFrame("Frame", nil, frame)))
  line:SetPoint("LEFT")
  line:SetWidth(piece.wide)
  line:SetHeight(piece.high)
  line.texts = {}
  MooSkin.Fill(UI.Soft(line, nil, 5), "ground", 0.9)
  UI.Edge(line)

  local bull = CreateFrame("Button", nil, line)

  bull:SetHeight(BULL)
  bull:SetPoint("LEFT", -5, 1)
  bull:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  bull.art = bull:CreateTexture(nil, "ARTWORK")
  bull.art:SetPoint("CENTER", bull, "LEFT", BULL / 2, 0)
  bull.art:SetTexture(BN.ART .. "Icon")
  -- a picture alone doesn't say that there's something behind it
  bull.words = My.Words(bull, 11, "LEFT", true)
  bull.words:SetPoint("LEFT", BULL + 3, -1)
  MooSkin.Ink(bull.words, "goldink")

  local function Big(size)
    bull.art:SetWidth(size)
    bull.art:SetHeight(size)
  end

  Big(BULL)
  bull:SetScript("OnClick", function(self, button)
    if button == "RightButton" then
      My.Move(not My.moving)
    else
      My.Quick(self)
    end
  end)
  bull:SetScript("OnEnter", function(self)
    Big(BULL + 4)
    MooSkin.Ink(self.words, "ink")
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText("Bull Necessities by Moophisto", 1, 0.82, 0.4)
    GameTooltip:AddLine(BN.Tongue("Click: your favorites, and a search for everything else."), 0.93, 0.9, 0.86, true)
    GameTooltip:AddLine(BN.Tongue("Right-click: move things around."), 0.93, 0.9, 0.86, true)
    GameTooltip:Show()
  end)
  bull:SetScript("OnLeave", function(self)
    Big(BULL)
    MooSkin.Ink(self.words, "goldink")
    GameTooltip:Hide()
  end)
  line.bull = bull

  -- one of the small signs next to it: its picture, and a golden light behind it
  local function Sign(picture, click, tip)
    local sign = CreateFrame("Button", nil, line)

    sign:SetWidth(TICKET)
    sign:SetHeight(piece.high)
    sign.art = sign:CreateTexture(nil, "ARTWORK")
    sign.art:SetPoint("CENTER")
    sign.art:SetWidth(TICKET)
    sign.art:SetHeight(TICKET)
    sign.art:SetTexture(picture)
    sign.ring = sign:CreateTexture(nil, "BACKGROUND")
    sign.ring:SetAllPoints()
    MooSkin.Fill(sign.ring, "goldink", 0.45)

    local lit = sign:CreateTexture(nil, "HIGHLIGHT")

    lit:SetAllPoints()
    MooSkin.Fill(lit, "veil", 0.1)
    sign:SetScript("OnClick", click)
    sign:SetScript("OnEnter", tip)
    sign:SetScript("OnLeave", function() GameTooltip:Hide() end)

    return sign
  end

  line.ticket = Sign("Interface\\HelpFrame\\OpenTicketIcon", TicketClick, TicketTip)
  line.finder = Sign("Interface\\LFGFrame\\LFG-Eye", FinderClick, FinderTip)
  PaintFinder()
  PaintTicket()
  piece.line = line
  Say()
end })

-- Experience, or a reputation that you watch

local HIGHEST = 80
local xp

local function Experience()
  if not xp then
    return
  end

  local level = UnitLevel("player")
  local name, standing, from, till, value = GetWatchedFactionInfo()

  xp.words = nil

  if level < HIGHEST then
    local have, all, rested = UnitXP("player"), max(1, UnitXPMax("player")), GetXPExhaustion() or 0

    xp.bar:SetMinMaxValues(0, all)
    xp.bar:SetValue(have)
    xp.bar:SetStatusBarColor(0.62, 0.36, 0.86)
    xp.rest:SetWidth(max(1, min(1, (have + rested) / all) * xp:GetWidth()))
    UI.Show(xp.rest, rested > 0)
    xp.words = format("%s / %s (%d%%)", BN.Number(have), BN.Number(all), floor(have / all * 100))
    xp:Show()
  elseif name and till > from then
    xp.bar:SetMinMaxValues(from, till)
    xp.bar:SetValue(value)
    xp.bar:SetStatusBarColor(0.32, 0.66, 0.36)
    xp.rest:Hide()
    xp.words = format("%s: %s / %s", name, BN.Number(value - from), BN.Number(till - from))
    xp:Show()
  else
    xp:Hide()
  end
end

for _, event in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "UPDATE_EXHAUSTION", "UPDATE_FACTION", "PLAYER_ENTERING_WORLD" }) do
  BN.On(event, Experience)
end

My.Piece({ id = "xp", letter = "x", title = "Experience", group = "bars",
  tip = "A thin line above the lowest one. At level 80 it's the reputation that you watch.",
  wide = 441, high = 5, make = function(piece, frame)
  xp = CreateFrame("Frame", nil, frame)
  xp:SetAllPoints(frame)
  xp:EnableMouse(true)
  xp.bar = My.Bar(xp, piece.wide, piece.high)
  xp.bar:SetPoint("LEFT")
  xp.rest = xp.bar:CreateTexture(nil, "BORDER")
  xp.rest:SetTexture(0.27, 0.42, 0.78, 0.55)
  xp.rest:SetPoint("TOPLEFT")
  xp.rest:SetPoint("BOTTOMLEFT")
  xp:SetScript("OnEnter", function(self)
    if self.words then
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(self.words, 1, 0.82, 0.4)
      GameTooltip:Show()
    end
  end)
  xp:SetScript("OnLeave", function() GameTooltip:Hide() end)
  piece.xp = xp
  Experience()
end })

-- The game's menu and your bags

local MENU = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "SocialsMicroButton", "PVPMicroButton", "LFDMicroButton",
  "SkillTreeMicroButton", "EchoJournalMicroButton", "ToolbeltMicroButton", "MainMenuMicroButton", "HelpMicroButton" }
local BAGS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "KeyRingButton" }
local strip

-- the game takes these buttons along into a vehicle, and gives them back to its own bar afterwards
local function Collect()
  if not strip then
    return
  end

  local before

  for _, name in ipairs(MENU) do
    local button = _G[name]

    if button then
      button:SetParent(strip)
      button:ClearAllPoints()

      if before then
        button:SetPoint("BOTTOMLEFT", before, "BOTTOMRIGHT", -3, 0)
      else
        button:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT", 0, 0)
      end

      before = button
    end
  end

  before = nil

  for _, name in ipairs(BAGS) do
    local button = _G[name]

    if button then
      button:SetParent(strip)
      button:ClearAllPoints()

      if before then
        button:SetPoint("BOTTOMRIGHT", before, "BOTTOMLEFT", -4, 0)
      else
        button:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT", 0, 2)
      end

      before = button
    end
  end
end

BN.On("UNIT_EXITED_VEHICLE", function(unit)
  if unit == "player" and strip then
    BN.After(1.5, function() My.Calm(Collect) end)
  end
end)

function My.StripClock()
  if strip and strip.fade and not My.moving then
    local goal = My.Over(strip) and 1 or 0
    local now = strip:GetAlpha()

    if now ~= goal then
      strip:SetAlpha(goal > now and min(1, now + 0.25) or max(0, now - 0.25))
    end
  elseif strip and strip:GetAlpha() < 1 then
    strip:SetAlpha(1)
  end
end

My.Piece({ id = "menu", letter = "z", title = "The game's menu and your bags", group = "bars",
  tip = "All small buttons of the game, and your bags. They hide in the lower right corner until the mouse is there.",
  wide = 560, high = 40, paths = { "modules.micromenu.enabled" }, make = function(piece, frame)
  strip = CreateFrame("Frame", nil, frame)
  strip:SetAllPoints(frame)
  piece.strip = strip
  Collect()
end, look = function(_, at)
  strip.fade = at.fade
  strip:SetAlpha(at.fade and 0 or 1)
end })

local since, long = 0, 0

BN.Start(function()
  local clock = CreateFrame("Frame")

  clock:SetScript("OnUpdate", function(_, elapsed)
    if not My.Built() then
      return
    end

    My.BarClock(elapsed)
    since, long = since + elapsed, long + elapsed

    if since >= 0.05 then
      since = 0
      My.StripClock()
    end

    if long >= 1 then
      long = 0
      Say()
    end
  end)
end)

My.OnLayout(function()
  if line then
    Say()
  end
end)
