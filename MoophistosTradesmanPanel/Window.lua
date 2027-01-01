-- The window: a menu at the left, a page at the right, an evening above the city behind it, and Moophisto on top. At the auction house it
-- lies on top of the game's own window, with three tabs below. The pages themselves are in the files that start with "Page".

local ADDON, TP = ...
local CreateFrame = MooSize.Frame

local UI = TP.UI
local format, gsub, lower = string.format, string.gsub, string.lower

local WIDTH, HEIGHT = 832, 434          -- as wide as the auction house, and just high enough to leave its tabs free
local ART = "Interface\\AddOns\\" .. ADDON .. "\\"
local MENU = 132
local REACH = 10                        -- the line of the open page goes on up to the page itself

TP.WIDE, TP.HIGH = 676, 372             -- the room that a page has
-- the second line of a door: what's behind it right now. Pages put a function in here, see TP.Lines.
TP.Lines = {}

-- One bad line must never keep the whole window from being drawn
function TP.Line(name)
  local ok, text, alarm = pcall(TP.Lines[name] or tostring, "")

  return ok and text or "", ok and alarm or nil
end

local window, content
local pages, order = {}, {}
local current                           -- the page that shows
local news, clock = 0, 0                -- news goes up with every change, so each window knows whether it's behind
local docked = false                    -- lies on top of the auction house
local away = false                      -- the auction house is open in the background, see "In the background" below
local tabs = {}

-- on top of the game's auction house, so that both move together
local function Attach()
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", AuctionFrame, "TOPLEFT", 0, -1)
end

-- The game's window in the place of one of ours, for this once. Every page that stands in for one of them says how: page.game = { on() = is there one to see right now, run(), macro() = it takes a click of the
-- game's own kind, tip }.
local ASIDE = "The game's window"

-- those that lie on top of the auction house
local HOUSE = {
  on = function() return docked and TP.AtAuction() end,
  run = function() AuctionFrameTab_OnClick(AuctionFrameTab1) end,
  tip = "The auction house the way the game shows it. The last three tabs below it bring this panel back.",
}

for _, name in ipairs({ "sell", "mine", "clean", "auto", "money", "buy", "deals", "affixes", "quests", "tomes", "ranks" }) do
  HOUSE[name] = true
end

-- our window for a page goes, whichever of the two it's in
function TP.StepAside(name)
  if TP.IsOut(name) then
    TP.PutBack(name)
  elseif TP.Shows(name) then
    TP.Close()
  end
end

-- the words for that at the bottom of a window. which(): the page that's in there
local function Aside(parent, which)
  local link = CreateFrame("Button", nil, parent)

  local function One()
    local page = which()

    return page and (page.game or HOUSE[page.name] and HOUSE) or nil
  end

  link:SetWidth(112)
  link:SetHeight(14)
  link.text = UI.Label(link, "GameFontHighlightSmall", 0, -1, 112, "RIGHT")
  link.text:SetText(ASIDE)
  link.text:SetTextColor(0.72, 0.68, 0.74)
  link:SetScript("OnClick", function()
    local one = One()

    if one and one.run then
      one.run()
      TP.Changed()
    end
  end)
  UI.Tip(link, ASIDE, function()
    local tip = One() and One().tip

    return type(tip) == "function" and tip() or tip
  end)
  UI.Cover(link, function() return One() and One().macro and One().macro() or nil end, TP.Changed)
  link:Hide()

  function link:Look(on)
    local one = One()

    UI.Show(self, on and one and one.on())
  end

  return link
end

local guided = false                    -- the how-to has had its turn in this session

-- A page: { name, title, icon, place in the menu, build(frame), refresh(), show(), hide(), news(), parts(), gold(), same }. news: a short text for the
-- menu. parts: names for what a walkthrough can point at, see Walk.lua: a frame, several of them, or { frame, x, y, width, height } for a piece
-- of one. And what it wants to know about the page. gold: this one has a big golden button in the menu. Returns the second line on it, and
-- whether that's an alarm: something waits for an answer. same: the name of a page that it shares its frame with.
function TP.Page(page)
  pages[page.name] = page
  order[#order + 1] = page
  table.sort(order, function(a, b) return a.place < b.place end)
end

-- what used to be a page of its own: { the page it's on now, which view of it }
local MOVED = { gold = { "piggy", "gold" }, storage = { "piggy", "things" }, bank = { "piggy", "how" }, bag = { "piggy", "bag" } }

function TP.Shows(name)
  name = MOVED[name] and MOVED[name][1] or name

  return window and window:IsShown() and current == name or TP.IsOut(name)
end

function TP.Visible()
  return window and window:IsShown() and true or false
end

-- The menu has ten doors, and each one says what's behind it right now. { icon, title, its pages, color }. A door with several pages shows them as
-- smaller lines below itself as long as it's open, and the first of them is the one that opens. The settings are the wheel at the top.
local DOORS = {
  { "INV_Misc_Map_01", "Home", { "home" } },
  { "*Coin", "DP market", { "market" } },
  { "INV_Misc_GroupLooking", "Player market", { "peers", "services" } },
  { "INV_Misc_Coin_02", "Sell", { "sell", "mine", "clean", "auto", "money" } },
  { "INV_Misc_Bag_10_Green", "Buy", { "buy", "quests", "deals" } },
  { "INV_Misc_Book_09", "Echo tomes", { "tomes", "ranks" } },
  { "Trade_BlackSmithing", "V affixes", { "affixes" }, "purple" },
  { "Trade_Alchemy", "Professions", { "crafts" } },
  { "INV_Letter_15", "Mail", { "mail" } },
  { "*PiggyIcon", "Moo's Piggy Bank", { "piggy" } },
}
local HIGH, BIGGER, SPACE = 28, 41, 2   -- the height of a door, of the golden one, and what's between two of them
local LOW, NEAR, IN = 19, 2, 14         -- the smaller lines: their height, what's between them, and how far they stand to the right

-- The colors of a door: its back, its back while it's open, its words. Affixes have the purple that their names have everywhere else.
local SHADES = {
  plain = { { 0.05, 0.045, 0.05, 0.86 }, { 0.6, 0.35, 0.1, 1 }, { 1, 0.82, 0 } },
  purple = { { 0.2, 0.08, 0.32, 0.95 }, { 0.44, 0.2, 0.66, 1 }, { 0.87, 0.68, 1 } },
}

local function DoorOf(name)
  for _, door in ipairs(DOORS) do
    for _, page in ipairs(door[3]) do
      if page == name then
        return door
      end
    end
  end
end

-- the parts of a page, and those of the window: its menu, the buttons in the menu, and what's at the top
function TP.Parts(name)
  local page, parts = pages[name], {}

  if window and page then
    for part, what in pairs(page.frame and page.parts and page.parts() or {}) do
      parts[part] = what
    end

    local door = DoorOf(name)
    local own = page.button and page.button:IsVisible()

    -- line, title: what to click in the menu to get there. That's the door as long as it's shut.
    parts.page, parts.menu = page.frame, { DOORS[1].button, DOORS[#DOORS].button }
    parts.line, parts.title = own and page.button or door and door.button, (own or not door) and (page.line or page.title) or door[2]
    parts.walk, parts.help, parts.window = window.walk, window.help, window
  end

  return parts
end

-- the page that shows, or nil
function TP.Current()
  return TP.Visible() and current or nil
end

function TP.HasPage(name)
  return name ~= nil and pages[name] ~= nil
end

-- the page that you've been on, for whoever opens the window without a wish
function TP.LastPage()
  return current or "home"
end

function TP.PageTitle(name)
  return pages[name] and pages[name].title or name
end

-- What shows right now, or did until something else has pushed it off the screen a moment ago: the page, and whether the auction house was open
local gone                              -- { page, house, at }

function TP.WasUp()
  if TP.Visible() then
    return current, TP.AtAuction()
  elseif gone and GetTime() - gone.at < 0.5 then
    return gone.page, gone.house
  end
end

-- puts the doors where they belong, and the pages of the open one below it
local function Layout(open)
  local top = 44

  for _, door in ipairs(DOORS) do
    door.button:ClearAllPoints()
    door.button:SetPoint("TOPLEFT", 10, -top)
    top = top + door.button:GetHeight()

    -- four of them only fit when they're a bit lower, and five when they're lower than that
    local less = #door[3] > 4 and 2 or #door[3] > 3 and 1 or 0

    for _, name in ipairs(#door[3] > 1 and door[3] or {}) do
      local line = pages[name].button

      UI.Show(line, door == open)

      if door == open then
        line:ClearAllPoints()
        line:SetPoint("TOPLEFT", 10 + IN, -top - math.max(1, NEAR - less))
        line:SetHeight(math.min(LOW - 2 * less, NEAR + LOW - 3 * less - 1))
        line.label:SetPoint("TOPLEFT", 9, less - 4)
        line.news:SetPoint("TOPLEFT", MENU - IN - 36, less - 4)
        top = top + NEAR + LOW - 3 * less
      end
    end

    top = top + SPACE
  end
end

-- the page that shows: a bright line with a white bar that goes on up to the page itself
local function Mark(button, on)
  if button.on ~= on then
    button.on = on
    button.back:ClearAllPoints()
    button.back:SetPoint("TOPLEFT")
    button.back:SetPoint("BOTTOMRIGHT", on and REACH or 0, 0)
    UI.Show(button.mark, on)
  end
end

-- on a bright line all words are white
local function Plain(text)
  return "|cffffffff" .. gsub(gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", "") .. "|r"
end

local laid                              -- the door that was open when the menu was laid out

-- Longer windows: with the tab under one of them its lists show more lines, and everything stays as big as it is. See Long.lua. high = how high it is by itself, extra = how much longer it is right now.

local ASIDE_TAB = 330                   -- at the auction house the game has tabs of its own below the window, so ours is so far to the right of the middle

-- how much longer it can get at the most, from its upper edge down to the edge of the screen
local function Depth(one, top)
  return math.max(0, top - one.high - 16)
end

-- The game's tabs below the auction house move down as far as our window there does
local function MoveTabs(far)
  if AuctionFrameTab1 and AuctionFrame and (AuctionFrameTab1.moo or 0) ~= far then
    AuctionFrameTab1.moo = far
    AuctionFrameTab1:ClearAllPoints()
    AuctionFrameTab1:SetPoint("TOPLEFT", AuctionFrame, "BOTTOMLEFT", 15, 12 - far)
  end
end

-- not on top of the auction house any more
local function Undock()
  docked = false
  MoveTabs(0)
end

local function Stretch(one, page, extra)
  if not one or one.folded or not page or not page.frame then
    return
  end

  extra = math.max(0, math.min(extra or tonumber(TP.opt.places["long_" .. one.place]) or 0, Depth(one, UIParent:GetHeight() / MooSize.K(one))))

  local can = MooLong.Set(page.frame, extra)
  local house = one == window and docked

  UI.Show(one.longer, can)
  one.longer:ClearAllPoints()
  one.longer:SetPoint("TOP", one, "BOTTOM", house and ASIDE_TAB or 0, 1)
  extra = can and extra or 0

  if extra ~= one.extra then
    local left, top = one:GetLeft(), one:GetTop()

    one.extra = extra
    one:SetHeight(one.high + extra)

    -- it hangs down from its upper edge
    if left and not house then
      one:ClearAllPoints()
      one:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
  end

  if house then
    MoveTabs(extra * MooSize.K(one) / MooSize.K(AuctionFrame))
  end
end

-- page() = the one that's in it, place = the name under which its length is kept
local function Longer(one, place, page)
  one.high, one.extra, one.place = one:GetHeight(), 0, place

  MooLong.Tab(one, one, { get = function() return one.extra end, put = function(extra)
    Stretch(one, page(), extra)
    TP.Changed()
  end, keep = function()
    TP.opt.places["long_" .. place] = one.extra > 0 and math.floor(one.extra + 0.5) or nil

    if not (one == window and docked) then
      UI.Keep(one, place)
    end
  end, step = function() return page() and page().frame and MooLong.Step(page().frame) or 20 end, room = function() return Depth(one, one:GetTop()) end })
  one.longer:Hide()
end

-- what a page has only made now takes part, too, and some get their first list later than themselves
local function Fresh(one, page)
  if one.extra > 0 then
    MooLong.Fresh(page.frame)
  elseif not one.longer:IsShown() and GetTime() - (one.asked or 0) > 1 then
    one.asked = GetTime()
    TP.Safe(Stretch, one, page)
  end
end

local function Refresh()
  if not window or not window:IsShown() or window.folded or not current then
    return
  end

  -- somebody without the key has no business there
  if pages[current] and pages[current].secret and not TP.Tester() then
    return TP.Go("home")
  end

  UI.Show(window.bull, TP.Tester())
  window.gold:SetText(TP.Money(GetMoney()))
  UI.Enable(window.pop, TP.CanOut(current))

  local open = DoorOf(current)

  if laid ~= (open or DOORS) then
    laid = open or DOORS
    Layout(open)
  end

  for _, door in ipairs(DOORS) do
    local button, on, several = door.button, door == open, #door[3] > 1

    Mark(button, on and not several)

    if button.alarm then
      local news, alarm = pages.market.gold()

      -- the light goes over it when something is new there, not all the time
      if button.said ~= news then
        button.said, button.newAt = news, GetTime()
      end

      button.still = on
      UI.Show(button.chosen, on)
      UI.Show(button.alarm, alarm)
      button.news:SetText(news)
      button.news:SetTextColor(alarm and 1 or 0.16, alarm and 1 or 0.07, alarm and 1 or 0.02)
      button.news:SetShadowColor(0, 0, 0, alarm and 0.6 or 0)
    else
      local shade = SHADES[door[4] or "plain"]
      local text = TP.Line(door[3][1])

      if on and several then
        button.back:SetTexture(0.36, 0.21, 0.07, 1)
      else
        button.back:SetTexture(unpack(shade[on and 2 or 1]))
      end

      if on then
        button.label:SetTextColor(1, 1, 1)
      else
        button.label:SetTextColor(unpack(shade[3]))
      end

      button.news:SetText(on and Plain(text) or text)
    end

    for _, name in ipairs(several and on and door[3] or {}) do
      local page = pages[name]
      local line, shows = page.button, name == current

      Mark(line, shows)
      line.back:SetTexture(shows and 0.6 or 0.05, shows and 0.35 or 0.045, shows and 0.1 or 0.05, shows and 1 or 0.86)
      line.label:SetTextColor(1, shows and 1 or 0.82, shows and 1 or 0)

      local news = page.news and page.news() or ""

      line.news:SetText(shows and Plain(news) or news)
    end
  end

  local page = pages[current]

  if page.refresh then
    TP.Safe(page.refresh, page.frame)
  end

  Fresh(window, page)
end

function TP.Changed()
  news = news + 1
end

local loot = 0                          -- the same for the bags alone
local PACE = 0.4                        -- seconds between two times that a window is made anew only because of the bags. The first time comes at once.

function TP.BagsChanged()
  loot = loot + 1
end

-- Is it time to make a window anew? one: { seen, loot, lootAt }, clock = seconds since the last time
local function Due(one, clock)
  if clock < 0.1 or clock < 1 and one.seen == news and (one.loot == loot or GetTime() - (one.lootAt or 0) < PACE) then
    return false
  elseif one.loot ~= loot then
    one.lootAt = GetTime()
  end

  one.seen, one.loot = news, loot

  return true
end

-- how often something has changed: for windows that stay on the screen when this one is shut
function TP.News()
  return news + loot
end

-- a line at the bottom of every open window: what has just happened, or why something didn't
function TP.Tell(text, bad)
  local told = false

  for _, one in ipairs(TP.Windows()) do
    one.word:SetText(bad and UI.ORANGE .. text .. "|r" or text)
    one.strip.till = GetTime() + 12
    one.strip:Show()
    told = true
  end

  if window and window.folded then
    window.said = { text = text, till = GetTime() + 12 }
  end

  if not told and text ~= "" then
    TP.Say(text)
  end
end

-- Something good has happened: Moophisto sees gold, and right below him it says in big words what it was
function TP.Cheer(text)
  TP.Happy()

  if window and window:IsShown() and not window.folded then
    window.cheer.text:SetText(text)
    window.cheer.till = GetTime() + 4
    window.cheer:Show()
  end
end

-- the picture behind everything, or just a dark color
function TP.SetSky(on)
  TP.opt.cow = on

  if window then
    UI.Show(window.sky, on)
    UI.Show(window.plain, not on)
  end
end

-- Moophisto on top of the window. There's only one of him: when he sits on something else, he isn't here.
local elsewhere = {}

local function ShowFace()
  if window and window.face then
    UI.Show(window.face, TP.opt.face and not next(elsewhere) and not window.folded)
  end
end

function TP.SetFace(on)
  TP.opt.face = on
  ShowFace()
end

function TP.FaceIsOn(popup, on)
  elsewhere[popup] = on or nil
  ShowFace()
end

-- The addon that has this panel as one of its parts gets a tab on top of the window, at the left. A click on it goes there, and its window takes the
-- place of this one.
local host

local function ShowHost()
  if not window or not host then
    return
  end

  if not window.host then
    local tab = CreateFrame("Button", nil, window)

    tab:SetPoint("BOTTOMLEFT", window, "TOPLEFT", 10, -1)
    tab:SetHeight(27)
    tab.back = tab:CreateTexture(nil, "BACKGROUND")
    tab.back:SetTexture(0.105, 0.08, 0.14, 1)
    tab.back:SetAllPoints()
    UI.Edge(tab, 0.95)
    tab.icon = tab:CreateTexture(nil, "ARTWORK")
    tab.icon:SetPoint("TOPLEFT", 4, -3)
    tab.icon:SetWidth(21)
    tab.icon:SetHeight(21)
    tab.label = UI.Label(tab, "GameFontNormal", 30, -7, 300)
    tab.label:SetHeight(14)

    local lit = tab:CreateTexture(nil, "HIGHLIGHT")

    lit:SetTexture(0.91, 0.6, 0.27, 0.2)
    lit:SetAllPoints()
    tab:SetScript("OnClick", function()
      local x, y = UI.Middle(window)

      PlaySound("igCharacterInfoTab")
      TP.Close()
      TP.Safe(host.open, x, y)
    end)
    UI.Tip(tab, "Back to the big window", "This one closes.")
    window.host = tab
  end

  window.host.icon:SetTexture(host.picture)
  window.host.label:SetText("Back to " .. host.name)
  window.host:SetWidth(window.host.label:GetStringWidth() + 42)
end

function TP.SetHost(one)
  host = one
  ShowHost()
end

-- x, y: the middle of the window, in the units of the screen. At the auction house it stays where it belongs.
function TP.PlaceWindow(x, y)
  if window and x and y and not docked then
    local k = MooSize.K(window)

    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k, y / k)
    window.face:Fit()
  end
end

-- Pages in windows of their own, so that several can be open at once. The game itself only ever keeps one of the mailbox, the bank and the auction
-- house open, but these pages also know what was there, and each of them opens what it needs when you click on something in it.

local outs = {}                         -- page -> its window, open or shut
-- the pages that can, and for each a button at the top of its window: { the part of the Toolbelt, words, tip }
local OWN = {
  mail = { "mail", "Open the mailbox", "Opens your mailbox right here." }, piggy = { "bank", "Open the bank", "Opens your bank right here." }, peers = {}, crafts = { "forge", "Place a forge", "Puts a forge and an anvil next to you for five minutes." },
  market = {}, services = {},
}
local BASE = 0.85                       -- they're a bit smaller than the panel, and that counts as 100%
-- where each one opens for the first time, from the middle of the screen, so that they don't lie on top of each other
local SPOTS = { mail = { -310, 110 }, piggy = { 310, 110 }, crafts = { -310, -70 }, peers = { 310, -70 }, market = { -60, 60 }, services = { 60, 20 } }

-- the page that a name stands for. The old names of what has moved still work, and the page opens where that is now.
local function Real(name)
  local moved = MOVED[name]

  if moved then
    TP.SetPiggy(moved[2])
  end

  return moved and moved[1] or name
end

function TP.CanOut(name)
  return OWN[MOVED[name] and MOVED[name][1] or name] ~= nil
end

function TP.IsOut(name)
  local one = outs[MOVED[name] and MOVED[name][1] or name]

  return one ~= nil and one:IsShown() and true or false
end

-- Is it there to be seen? Not when its window is folded up, and something that's only a view of a page now has to be the one that shows.
function TP.IsOutOn(name)
  local moved = MOVED[name]

  return TP.IsOut(name) and not outs[moved and moved[1] or name].folded and (not moved or TP.PiggyShows() == moved[2])
end

-- there, but folded up to a small bar
function TP.IsSmall(name)
  return TP.IsOut(name) and outs[MOVED[name] and MOVED[name][1] or name].folded or false
end

-- all windows that are open right now, the big one first
function TP.Windows()
  local list = {}

  if window and window:IsShown() and not window.folded then
    list[1] = window
  end

  for _, one in pairs(outs) do
    if one:IsShown() and not one.folded then
      list[#list + 1] = one
    end
  end

  return list
end

-- builds a page for the first time, and returns it with its frame
local function Built(name)
  local page = pages[name]
  local host = pages[page.same or name]

  if not host.frame then
    host.frame = CreateFrame("Frame", nil, content)
    host.frame:SetPoint("TOPLEFT", 0, 0)
    host.frame:SetWidth(TP.WIDE)
    host.frame:SetHeight(TP.HIGH)
    TP.Safe(host.build, host.frame)
  end

  page.frame = host.frame

  return page
end

-- Its size and its place. Older versions had three sizes, and kept its place in the units of the window.
local function Seat(one, name)
  local places, place = TP.opt.places, "out_" .. name
  local at, size = places["own" .. name], tonumber(places["size" .. name])

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local k = size and size / 100 or BASE

    places[place] = { math.floor(at[1] * k + 0.5), math.floor(at[2] * k + 0.5) }
  end

  if size then
    places["big_" .. place] = math.floor(size / BASE + 0.5)
  end

  places["own" .. name], places["size" .. name] = nil, nil
  UI.Sizable(one, place, { base = BASE })
  UI.Place(one, place, SPOTS[name][1] * BASE, SPOTS[name][2] * BASE)
end

local function BuildOut(name)
  local page, tool = pages[name], OWN[name]
  local one = CreateFrame("Frame", "TradesmanPanelOwn" .. name, UIParent)

  outs[name] = one
  one.clock, one.seen = 0, -1
  one:SetWidth(TP.WIDE + 20)
  one:SetHeight(TP.HIGH + 60)
  one:SetFrameStrata("HIGH")
  one:SetToplevel(true)
  one:Hide()
  UI.Drag(one, "out_" .. name)
  tinsert(UISpecialFrames, "TradesmanPanelOwn" .. name)

  local back = one:CreateTexture(nil, "BACKGROUND")

  back:SetTexture(0.1, 0.085, 0.115, 1)
  back:SetAllPoints()
  UI.Edge(one, 0.95)

  local bar = one:CreateTexture(nil, "BORDER")

  bar:SetTexture(0.03, 0.025, 0.035, 0.72)
  bar:SetPoint("TOPLEFT", 1, -1)
  bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetHeight(31)
  UI.Picture(UI.Icon(one, 8, -5, 23), page.icon)
  UI.Label(one, "GameFontNormalLarge", 40, -9, 220):SetText(page.title)
  UI.Fold(one, 300, 32, -26, -5, function(folded)
    UI.Show(one.mini, folded)
    one.clock, one.seen = 1, -1

    -- a click on the small bar and the mailbox is there again, wherever you are
    if not folded and name == "mail" and not TP.AtMail() and TP.Owns("mail") then
      TP.OpenPart("mail")
    end
  end)
  -- folded up it says in a few words what's in there
  one.mini = UI.Label(one, "GameFontHighlightSmall", 112, -11, 134)
  one.mini:SetJustifyH("RIGHT")
  one.mini:Hide()

  if tool[1] then
    one.tool = UI.Push(one, tool[2], 296, -5, 126, function()
      local ok, why = TP.OpenPart(tool[1])

      TP.Tell(ok and "" or why, not ok)
    end)
    UI.Tip(one.tool, tool[2], tool[3])
  end

  one.back = UI.Quiet(UI.Push(one, "Back into the panel", 484, -5, 140, function()
    -- whoever wants the mail in the panel gets it there from now on
    TP.opt.mailout = name ~= "mail" and TP.opt.mailout
    one:Hide()
    TP.Go(name)
  end))

  local close = CreateFrame("Button", nil, one, "UIPanelCloseButton")

  one.stay[close] = true
  close:SetPoint("TOPRIGHT", 2, 1)
  close:SetScript("OnClick", function() one:Hide() end)
  one.content = CreateFrame("Frame", nil, one)
  one.content:SetPoint("TOPLEFT", 10, -40)
  one.content:SetWidth(TP.WIDE)
  one.content:SetHeight(TP.HIGH)
  one.strip = CreateFrame("Frame", nil, one)
  one.strip:SetPoint("BOTTOMLEFT", 10, 2)
  one.strip:SetWidth(TP.WIDE)
  one.strip:SetHeight(16)
  one.strip:SetFrameLevel(one:GetFrameLevel() + 45)
  one.strip:Hide()
  one.aside = Aside(one, function() return page end)
  one.aside:SetPoint("BOTTOMRIGHT", -26, 3)
  one.word = UI.Label(one.strip, "GameFontHighlightSmall", 4, -2, TP.WIDE - 8)
  one.word:SetHeight(12)
  one:SetScript("OnHide", function(self)
    GameTooltip:Hide()

    if page.hide then
      TP.Safe(page.hide)
    end

    -- its page belongs to the panel again
    page.frame:Hide()
    MooSize.Under(page.frame, content)
    page.frame:ClearAllPoints()
    page.frame:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
    TP.Changed()
  end)
  one:SetScript("OnUpdate", function(self, elapsed)
    self.clock = self.clock + elapsed

    if self.folded then
      if self.clock >= 0.5 then
        self.clock = 0
        self.mini:SetText(name == "mail" and TP.MailWords() or TP.Line(name) or "")
      end

      return
    end

    if self.strip.till and GetTime() > self.strip.till then
      self.strip.till = nil
      self.strip:Hide()
    end

    self.aside:Look(not self.strip:IsShown())

    if Due(self, self.clock) then
      self.clock = 0

      if self.tool then
        local there = name == "mail" and TP.AtMail() and "The mailbox is open" or name == "piggy" and TP.AtBank() and "The bank is open"

        UI.Enable(self.tool, TP.Owns(tool[1]) and not there)
        self.tool:SetText(there or tool[2])
      end

      if page.refresh then
        TP.Safe(page.refresh, page.frame)
      end

      Fresh(self, page)
    end
  end)
  Seat(one, name)
  Longer(one, "out_" .. name, function() return page end)
end

local Build                             -- the big window, see below

-- Puts a page into a window of its own. Returns false for those that belong to the auction house's window.
function TP.PopOut(name)
  name = Real(name)

  if not TP.CanOut(name) or not pages[name] then
    return false
  elseif TP.IsOut(name) then
    outs[name]:Fold(false)
    outs[name]:Raise()
    return true
  end

  if not window then
    Build()
    ShowHost()
  end

  local page = Built(name)

  -- it leaves the big window, and that one goes home
  if current == name then
    if window:IsShown() then
      TP.Go("home")
    else
      current = nil
    end
  end

  if not outs[name] then
    BuildOut(name)
  end

  local one = outs[name]

  MooSize.Under(page.frame, one.content)
  page.frame:ClearAllPoints()
  page.frame:SetPoint("TOPLEFT", one.content, "TOPLEFT", 0, 0)
  page.frame:Show()
  one.clock, one.seen = 1, -1
  one:Show()
  one:Fold(false)
  one:Raise()

  if page.show then
    TP.Safe(page.show)
  end

  TP.Safe(Stretch, one, page)

  return true
end

function TP.PutBack(name)
  if TP.IsOut(name) then
    outs[MOVED[name] and MOVED[name][1] or name]:Hide()
  end
end

-- for a walkthrough, because that points at things in the big window
function TP.GatherPages()
  for _, one in pairs(outs) do
    one:Hide()
  end
end

-- to Dalaran, to meet somebody
function TP.Travel()
  local ok, why = TP.GoToDalaran()

  TP.Tell(ok and "On the way to Dalaran. Stand still until the cast is done." or why, not ok)
end

-- Where the auction house is. Its window belongs to the game, which puts it back to the left whenever another window opens or closes. As soon as
-- you've dragged it somewhere, it goes back to your place right after that.
local holding = false

local function HoldHouse()
  local at = TP.opt.places.house

  if type(at) == "table" and at[1] and at[2] and not holding then
    holding = true
    AuctionFrame:ClearAllPoints()
    AuctionFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at[1], at[2])
    holding = false
  end
end

local function MoveHouse()
  AuctionFrame:StartMoving()
end

-- which of the three tabs at the auction house a page belongs to
local BELONGS = { mine = "sell", clean = "sell", auto = "sell", money = "sell", quests = "buy", deals = "buy", affixes = "buy", ranks = "tomes" }

local function DropHouse()
  AuctionFrame:StopMovingOrSizing()

  local x, y = AuctionFrame:GetLeft(), AuctionFrame:GetTop()

  if x and y then
    TP.opt.places.house = { math.floor(x + 0.5), math.floor(y + 0.5) }
    HoldHouse()
  end

  if window then
    window.face:Fit()
  end
end

-- the game's own pages of the auction house can be dragged, too
local function FreeHouse()
  AuctionFrame:SetMovable(true)
  AuctionFrame:SetClampedToScreen(true)
  hooksecurefunc(AuctionFrame, "SetPoint", HoldHouse)

  if not AuctionFrame:GetScript("OnDragStart") then
    AuctionFrame:EnableMouse(true)
    AuctionFrame:RegisterForDrag("LeftButton")
    AuctionFrame:SetScript("OnDragStart", MoveHouse)
    AuctionFrame:SetScript("OnDragStop", DropHouse)
  end

  HoldHouse()
end

-- In the background. Folded up at the auction house, this panel is a small bar, the game's own window is gone, and the auction house itself is still open: so one can fight, quest and talk to people while it
-- sells, scans and waits with the lasso. The game would close it together with its window, and it would push that window off the screen for nearly every other one, a quest, the quest log or the map. So with
-- this panel on top, that window only closes the auction house when it's you who closes it. When another one takes its place, this panel folds up by itself.
local BAR = 380                         -- how wide the bar is
local AGAIN = { 3, 6, 12, 25, 50 }      -- seconds until the Toolbelt opens it once more, when it has closed in the background and it wasn't you
local STAYED = 120                      -- after so many seconds the next time is the first one again
local LATE = 6                          -- seconds for it to open

local forced = false                    -- another window has pushed it there, it wasn't your click
local hush = false                      -- it's this file that hides the game's window
local pushed = false                    -- that window is gone, and nobody knows yet what for
local quietly = false                   -- a click on a tab that's only for the game
local returning                         -- the way back that's on: { tries }
local called = -99                      -- when the Toolbelt was asked for it, for the background
local openedAt = -99

local function Special(on)
  for index = #UISpecialFrames, 1, -1 do
    if UISpecialFrames[index] == "TradesmanPanelWindow" then
      table.remove(UISpecialFrames, index)
    end
  end

  -- Escape closes the window, but not the bar: in a fight that key is for other things
  if on then
    tinsert(UISpecialFrames, "TradesmanPanelWindow")
  end
end

-- what else the game puts away together with its window
local function Tidy()
  if type(StaticPopup_Hide) == "function" then
    StaticPopup_Hide("BUYOUT_AUCTION")
    StaticPopup_Hide("CANCEL_AUCTION")
  end

  if AuctionDressUpFrame then
    HideUIPanel(AuctionDressUpFrame)
  end

  -- a right-click in the bags uses things again
  if type(SetAuctionsTabShowing) == "function" then
    SetAuctionsTabShowing(false)
  end
end

local function HideHouse()
  hush = true
  HideUIPanel(AuctionFrame)
  hush = false

  if AuctionFrame:IsShown() then
    hush = true
    AuctionFrame:Hide()
    hush = false
  end
end

-- the game shows how many of a series are up in the middle of the screen
local function Progress(on)
  if AuctionProgressFrame and AuctionProgressFrame.SetAlpha then
    AuctionProgressFrame:SetAlpha(on and 1 or 0)
  end
end

-- into the background
local function PutAway(byItself)
  if away or not window or not TP.AtAuction() then
    return
  end

  away, docked, forced, returning, openedAt = true, false, byItself and true or false, nil, GetTime()
  HideHouse()
  -- until it's back nobody else's window has to make room for it
  AuctionFrame:SetAttribute("UIPanelLayout-area", nil)
  Special(false)
  Progress(false)
  window:Fold(true)
  MooSize.Fit(window)

  local at, k = TP.opt.places.bar, MooSize.K(window)

  if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
    local right, top = MooSize.Inside(at[1], at[2])

    window:ClearAllPoints()
    window:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right / k, top / k)
  end

  TP.Changed()
end

-- no background any more. The auction house may still be open.
local function Forget()
  away, forced, returning = false, false, nil
  AuctionFrame:SetAttribute("UIPanelLayout-area", "doublewide")
  Special(true)
  Progress(true)
end

-- a tab of ours, without going to its page
local function PickTab(name)
  for index, tab in ipairs(tabs) do
    if tab.page == (BELONGS[name or ""] or name) or index == #tabs then
      quietly = true
      AuctionFrameTab_OnClick(tab.page == (BELONGS[name or ""] or name) and tab or tabs[1])
      quietly = false
      return
    end
  end
end

-- and back on the screen, with this panel on top again
local function ComeOut()
  Forget()

  if not TP.AtAuction() then
    MooSize.Fit(window)
    UI.Place(window, "window", 0, 40)
    return
  end

  ShowUIPanel(AuctionFrame)

  if AuctionFrame:IsShown() then
    PickTab(current)
    docked = true
    MooSize.Fit(window)
    Attach()
    TP.Safe(Stretch, window, pages[current])
  end
end

-- your own click: the auction house closes, wherever it is
local function Leave()
  if away then
    Forget()

    if TP.AtAuction() then
      CloseAuctionHouse()
    end
  elseif docked and AuctionFrame then
    Undock()
    HideUIPanel(AuctionFrame)
  end
end

TP.LeaveHouse = Leave

-- Is it only open in the background, and nothing goes up for sale right now? Then other things may go on as if it was shut.
function TP.HouseAway()
  return away and TP.AtAuction() and not TP.PostingAll() and not TP.Posting() and true or false
end

function TP.InBackground()
  return away
end

-- It has closed in the background, and it wasn't you: a loading screen, or the server. At an auctioneer that means that you've walked away. The Toolbelt opens it again, a few times at most.
local Lost

local function Return(mine)
  if returning ~= mine or not away or TP.AtAuction() then
    return
  end

  local ok, _, rest = TP.OpenPart("auction", true)

  if ok then
    called = GetTime()
    TP.After(LATE, function()
      if returning == mine and away and not TP.AtAuction() then
        Lost()
      end
    end)
  else
    -- dead, or the Toolbelt has just done something else
    TP.After(rest or 4, function() Return(mine) end)
  end
end

function Lost()
  local tries = (returning or GetTime() - openedAt > STAYED) and (returning and returning.tries or 0) + 1 or (window.tries or 0) + 1

  window.tries = tries

  if not TP.Owns("auction") or not AGAIN[tries] then
    TP.Say(TP.Owns("auction") and "The auction house doesn't stay open here. A click on the bull at the minimap opens it again." or "The auction house has closed, because its auctioneer is too far away now. With the "
      .. "Toolbelt's one it stays open wherever you go.")
    window.tries = 0
    TP.Close()
    return
  end

  local mine = { tries = tries }

  returning = mine
  TP.After(AGAIN[tries], function() Return(mine) end)
  TP.Changed()
end

-- the game closes the auction house together with its window. This way it only does when it's meant.
local function KeepOpen()
  local close = AuctionFrame:GetScript("OnHide")

  AuctionFrame:SetScript("OnHide", function(self, ...)
    if hush then
      Tidy()
    elseif docked then
      local more = { ... }

      pushed = true
      Tidy()
      -- Another window says in the same moment that it's there, see below. If none does, it was you.
      TP.After(0, function()
        if pushed then
          pushed = false

          if close then
            close(self, unpack(more))
          end
        end
      end)
    elseif close then
      close(self, ...)
    end
  end)
  hooksecurefunc("ShowUIPanel", function()
    if pushed then
      pushed = false
      PutAway(true)
    end
  end)
end

-- What goes on, for the bar: a line, and whether the button "Next" has something to do
local function Doing()
  local run = TP.PostingAll()

  if run and run.wait then
    return format("%s is next, %d of %d", run.name or "One more", math.min(run.at, run.all), run.all), true
  elseif run then
    return format("Selling %s, %d of %d", run.name or "", math.min(run.at, run.all), run.all) .. (TP.HandsFull() and ". " .. TP.HandsFull() or "")
  elseif away and not TP.AtAuction() then
    return "The auction house opens again in a moment"
  elseif TP.ScanBusy() then
    local job = TP.ScanBusy()

    if job ~= true and job.part and job.part > 0 then
      return format("Scanning the auction house, %d%%", job.part * 100)
    elseif job ~= true and job.pages and (job.page or 0) > 1 and job.first then
      return format("Scanning the auction house, %s left", UI.Time((GetTime() - job.first) / job.page * (job.pages - job.page)))
    end

    return "Scanning the auction house"
  elseif window.said and GetTime() < window.said.till then
    -- there's only room for the first sentence
    return string.match(window.said.text, "^(.-)%. ") or window.said.text
  elseif away then
    local count = TP.CountLassos()

    return count > 0 and format("The lasso watches %s", TP.Plural(count, "thing")) or "The auction house stays open in the background"
  end
end

local function Small(elapsed)
  clock = clock + elapsed

  if clock < 0.2 then
    return
  end

  clock = 0

  local words, click = Doing()

  UI.Show(window.doing, words)
  UI.Show(window.next, click)
  window.doing:SetText(words or "")
  window.doing:SetWidth(BAR - 48 - 56 - (click and 70 or 0))
  window.title:ClearAllPoints()
  window.title:SetPoint("TOPLEFT", 48, words and -4 or -10)
  window.title:SetFontObject(MooSize.Font(words and "GameFontNormal" or "GameFontNormalLarge"))
end

function Build()
  window = CreateFrame("Frame", "TradesmanPanelWindow", UIParent)
  window:SetWidth(WIDTH)
  window:SetHeight(HEIGHT)
  -- at the auction house it hangs on the game's window, and it's never smaller than that one there
  UI.Sizable(window, "window", { held = function() return docked end, low = function() return docked and 100 or nil end, after = function(self)
    if self.face then
      self.face:Fit()
    end
  end })
  UI.Place(window, "window", 0, 40)
  Longer(window, "window", function() return pages[current] end)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  window:EnableMouse(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:RegisterForDrag("LeftButton")
  -- at the auction house it lies on top of the game's window, and both move together
  window:SetScript("OnDragStart", function(self)
    self.dragged = docked and "house" or "window"

    if docked then
      MoveHouse()
    else
      self:StartMoving()
    end
  end)
  window:SetScript("OnDragStop", function(self)
    if self.dragged == "house" then
      DropHouse()
      return
    end

    self:StopMovingOrSizing()

    if away then
      -- the bar has a place of its own: its upper right corner
      local k = MooSize.K(self)

      if self:GetRight() then
        TP.opt.places.bar = { math.floor(self:GetRight() * k + 0.5), math.floor(self:GetTop() * k + 0.5) }
      end
    else
      UI.Keep(self, "window")
    end

    self.face:Fit()
  end)
  window:Hide()
  tinsert(UISpecialFrames, "TradesmanPanelWindow")

  window.sky = window:CreateTexture(nil, "BACKGROUND")
  window.sky:SetTexture(ART .. "Sky")
  window.sky:SetTexCoord(0, WIDTH / 1024, 0, HEIGHT / 512)
  window.sky:SetAllPoints()
  window.plain = window:CreateTexture(nil, "BACKGROUND")
  window.plain:SetTexture(0.1, 0.085, 0.115, 1)
  window.plain:SetAllPoints()
  UI.Edge(window, 0.95)

  local bar = window:CreateTexture(nil, "BORDER")

  bar:SetTexture(0.03, 0.025, 0.035, 0.72)
  bar:SetPoint("TOPLEFT", 1, -1)
  bar:SetPoint("TOPRIGHT", -1, -1)
  bar:SetHeight(35)

  local icon = window:CreateTexture(nil, "ARTWORK")

  icon:SetTexture(ART .. "Icon")
  icon:SetPoint("TOPLEFT", 10, -4)
  icon:SetWidth(29)
  icon:SetHeight(29)

  local title = MooSize.Text(window, "GameFontNormalLarge")

  title:SetPoint("TOPLEFT", 48, -10)
  title:SetText("Moophisto's Tradesman Panel")
  window.title = title
  -- the bar says what goes on
  window.doing = UI.Label(window, "GameFontHighlightSmall", 48, -20, BAR - 104)
  window.doing:SetHeight(12)
  window.doing:Hide()

  local version = MooSize.Text(window, "GameFontDisableSmall")

  version:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 8, 1)
  version:SetText(TP.VERSION)

  -- only there with Moophisto's own key, see Refine.lua
  local bull = CreateFrame("Button", nil, window)

  bull:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 262, 3)
  bull:SetWidth(18)
  bull:SetHeight(18)
  bull.art = bull:CreateTexture(nil, "ARTWORK")
  bull.art:SetTexture("Interface\\AddOns\\MoophistosTradesmanPanel\\Icon")
  bull.art:SetAllPoints()
  bull:SetScript("OnClick", function() TP.Go("refine") end)
  UI.Tip(bull, "Raw and refined", "Only you see this one.")
  bull:Hide()
  window.bull = bull
  UI.Fold(window, BAR, 36, -27, -7, function(folded)
    if folded and docked then
      PutAway()
    elseif not folded and away then
      ComeOut()
    elseif not folded and docked then
      -- at the auction house it belongs on top of the game's window again, so that both move together
      Attach()
    end

    if not folded then
      window.doing:Hide()
      window.next:Hide()
      title:ClearAllPoints()
      title:SetPoint("TOPLEFT", 48, -10)
      title:SetFontObject(MooSize.Font("GameFontNormalLarge"))
    end

    UI.Show(version, not folded)

    UI.Show(window.sky, TP.opt.cow and not folded)
    UI.Show(window.plain, not TP.opt.cow or folded)
    ShowFace()

    if not folded then
      window.face:Fit()
    end
  end)

  window.next = UI.Push(window, "Next", BAR - 56 - 66, -7, 64, function()
    local run = TP.PostingAll()

    if run and run.wait then
      run.wait()
    end
  end)
  window.stay[window.next] = true
  window.next:Hide()
  UI.Tip(window.next, "Post the next one", "The game wants a click from you for each auction.")
  UI.Tip(window.fold, function() return window.folded and "Open it again" or "Fold it up" end, function()
    return window.folded and (away and "The auction house has been open all the time." or "Everything is still there.") or docked and "Only a small bar stays, and the auction house stays open in the background: selling, scanning and "
      .. "the lasso go on while you fight, quest or talk to people. Drag the bar wherever you like. The cross closes the auction house.\n\nA double-click on the title does the same." or "Only the title bar stays, and "
      .. "everything goes on. A double-click on the bar does the same."
  end)

  window.gold = UI.Label(window, "GameFontHighlight", 434, -12, 150, "RIGHT")
  window.pop = UI.Quiet(UI.Push(window, "", 592, -7, 36, function()
    TP.opt.mailout = current == "mail" or TP.opt.mailout
    TP.PopOut(current)
  end))

  -- two small windows, one behind the other
  for index, at in ipairs({ { 16, -4 }, { 10, -8 } }) do
    local sheet = CreateFrame("Frame", nil, window.pop)

    sheet:SetPoint("TOPLEFT", at[1], at[2])
    sheet:SetWidth(12)
    sheet:SetHeight(9)
    sheet:SetFrameLevel(window.pop:GetFrameLevel() + index)

    local back = sheet:CreateTexture(nil, "BACKGROUND")

    back:SetTexture(0.2, 0.13, 0.05, 1)
    back:SetAllPoints()
    UI.Edge(sheet, 1, 1, 0.82, 0.4)
  end

  UI.Tip(window.pop, "Its own window", function()
    return TP.CanOut(current) and "Puts this page into a window of its own, which you can drag anywhere. Several can be open at once: mail, Moo's Piggy Bank, professions and the markets."
      or "Mail, Moo's Piggy Bank, professions and the markets can have a window of their own, and several can be open at once. This page stays in here."
  end)
  window.walk = UI.Quiet(UI.Push(window, "Walkthrough", 631, -7, 96, function() TP.Walkthrough() end))
  UI.Tip(window.walk, "Walkthrough", "Pick what you want to do, for example sell something, and I take you there step by step and point at every button.")

  window.help = UI.Quiet(UI.Push(window, "?", 730, -7, 24, function() TP.Guide() end))
  UI.Tip(window.help, "What's this page?", "Explains the page that you're on. A click on Moophisto does the same, and /mtp help.")

  window.face = UI.Face(window, 320, 8, "MEDIUM", "Click me, and I explain this page to you.", function() TP.Guide() end)
  TP.SetSky(TP.opt.cow)
  TP.SetFace(TP.opt.face)

  local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")

  window.stay[close] = true
  close:SetPoint("TOPRIGHT", 0, -2)
  close:SetScript("OnClick", function()
    -- at the auction house the cross closes all of it. The game's own window is one tab away.
    Leave()
    TP.Close()
  end)

  -- a line of the menu: a dark back, and a white bar at the left for the page that shows
  local function AddLine(width, height, go, title, about)
    local button = CreateFrame("Button", nil, window)

    button:SetWidth(width)
    button:SetHeight(height)
    button:SetScript("OnClick", go)
    button.back = button:CreateTexture(nil, "BACKGROUND")
    button.back:SetAllPoints()
    button.mark = button:CreateTexture(nil, "OVERLAY")
    button.mark:SetTexture(1, 0.98, 0.9, 1)
    button.mark:SetPoint("TOPLEFT")
    button.mark:SetPoint("BOTTOMLEFT")
    button.mark:SetWidth(3)
    button.lit = button:CreateTexture(nil, "HIGHLIGHT")
    button.lit:SetAllPoints()
    button.lit:SetTexture(0.91, 0.6, 0.27, 0.2)
    button.on = false
    button.mark:Hide()
    UI.Tip(button, title, about)

    return button
  end

  for _, door in ipairs(DOORS) do
    local golden, first = door[1] == "*Coin", pages[door[3][1]]
    local button = AddLine(MENU, golden and BIGGER or HIGH, function() TP.Go(door[3][1]) end, door[2], first.about)

    button.icon = UI.Icon(button, golden and 5 or 5, golden and -5 or -3, golden and 31 or 22)
    button.label = UI.Label(button, "GameFontNormal", golden and 41 or 31, golden and -7 or -2, MENU - (golden and 42 or 32))
    button.label:SetHeight(13)
    button.news = UI.Label(button, "GameFontHighlightSmall", golden and 41 or 31, golden and -24 or -15, MENU - (golden and 43 or 34))
    button.news:SetHeight(12)
    UI.Picture(button.icon, door[1])
    button.label:SetText(door[2])

    if golden then
      UI.Gild(button.back, "gold")
      UI.Shine(button)
      UI.Rim(button)
      button.lit:SetTexture(1, 1, 1, 0.22)
      button.label:SetTextColor(0.16, 0.07, 0.02)
      button.label:SetShadowColor(0, 0, 0, 0)
      button.alarm = button:CreateTexture(nil, "ARTWORK")
      button.alarm:SetTexture(0.55, 0.04, 0.02, 1)
      button.alarm:SetPoint("TOPLEFT", 37, -22)
      button.alarm:SetPoint("BOTTOMRIGHT", -4, 5)
      button.chosen = CreateFrame("Frame", nil, button)
      button.chosen:SetPoint("TOPLEFT", 2, -2)
      button.chosen:SetPoint("BOTTOMRIGHT", -2, 2)
      UI.Edge(button.chosen, 1, 1, 0.98, 0.9)
    elseif door[4] then
      UI.Edge(button, 0.9, 0.62, 0.36, 0.95)
    else
      UI.Edge(button, 0.4)
    end

    door.button = button

    for _, name in ipairs(door[3]) do
      local page = pages[name]

      if #door[3] == 1 then
        page.button = button
      else
        local line = AddLine(MENU - IN, LOW, function() TP.Go(name) end, page.line or page.title, page.about)

        UI.Edge(line, 0.3)
        line.label = UI.Label(line, "GameFontNormalSmall", 9, -4, MENU - IN - 36)
        line.label:SetText(page.line or page.title)
        line.news = UI.Label(line, "GameFontHighlightSmall", MENU - IN - 36, -4, 30, "RIGHT")
        line:Hide()
        page.button = line
      end
    end
  end

  -- the settings: a wheel at the top
  window.wheel = UI.Quiet(UI.Push(window, "", 757, -7, 26, function() TP.Go("settings") end))

  local wheel = UI.Icon(window.wheel, 5, -3, 16)

  -- above the button's own face, which lies in the same layer and may be the one that shows
  wheel:SetDrawLayer("OVERLAY")
  UI.Picture(wheel, "Trade_Engineering")
  UI.Tip(window.wheel, "Settings", "What the panel does by itself, and how it looks.")
  pages.settings.button = window.wheel

  content = CreateFrame("Frame", nil, window)
  content:SetPoint("TOPLEFT", 146, -44)
  content:SetWidth(TP.WIDE)
  content:SetHeight(TP.HIGH)

  -- the line at the bottom gets something dark behind it, or the grass eats it
  window.strip = CreateFrame("Frame", nil, window)
  window.strip:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 146, 17)
  window.strip:SetWidth(TP.WIDE)
  window.strip:SetHeight(16)
  window.strip:SetFrameLevel(window:GetFrameLevel() + 45)               -- a walkthrough doesn't make it dark
  window.strip:Hide()

  local dark = window.strip:CreateTexture(nil, "BACKGROUND")

  dark:SetTexture(0.03, 0.025, 0.035, 0.85)
  dark:SetAllPoints()
  window.word = UI.Label(window.strip, "GameFontHighlightSmall", 6, -2, TP.WIDE - 12)
  window.word:SetHeight(12)

  -- as long as there is nothing to say: how many use this panel, and how to reach Moophisto
  window.footer = MooHerd:Footer(window, "T")
  window.footer:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 150, 18)
  window.footer:SetWidth(TP.WIDE - 8)
  window.aside = Aside(window, function() return pages[current] end)
  window.aside:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 512, 18)

  -- the good news
  window.cheer = CreateFrame("Frame", nil, window)
  window.cheer:SetPoint("TOP", 0, -42)
  window.cheer:SetWidth(500)
  window.cheer:SetHeight(38)
  window.cheer:SetFrameLevel(window:GetFrameLevel() + 46)
  window.cheer:Hide()

  local face = window.cheer:CreateTexture(nil, "BACKGROUND")

  face:SetAllPoints()
  UI.Gild(face, "gold")
  UI.Rim(window.cheer)
  window.cheer.text = UI.Label(window.cheer, "GameFontNormalLarge", 10, -11, 480, "CENTER")
  window.cheer.text:SetHeight(18)
  window.cheer.text:SetTextColor(0.16, 0.07, 0.02)
  window.cheer.text:SetShadowColor(0, 0, 0, 0)

  -- behind a small window that wants an answer everything goes dark, so that no button of the page looks like one of its own
  window.shade = CreateFrame("Frame", nil, window)
  window.shade:SetPoint("TOPLEFT", 0, -36)
  window.shade:SetPoint("BOTTOMRIGHT")
  window.shade:SetFrameLevel(window:GetFrameLevel() + 44)
  window.shade:Hide()

  local sheet = window.shade:CreateTexture(nil, "BACKGROUND")

  sheet:SetTexture(0.02, 0.015, 0.03, 0.62)
  sheet:SetAllPoints()

  window:SetScript("OnShow", function(self)
    self.face:Fit()
    TP.Changed()
    TP.LassoGo()
    TP.CountBuilds()
  end)
  window:SetScript("OnHide", function(self)
    GameTooltip:Hide()

    -- the big map hides everything for a while, and after that this window is there again
    if self:IsShown() and (docked or away) then
      return
    end

    UI.CloseQuestion()
    TP.DropPurchase()

    if pages[current] and pages[current].hide then
      TP.Safe(pages[current].hide)
    end

    gone = { page = current, house = docked or away, at = GetTime() }

    -- nobody can see the bar any more, so nothing goes on behind it
    if away then
      self.folded = self.folded
      Leave()
    end

    -- without this panel on top of it, the auction house shows its own first page again
    if docked then
      Undock()
      MooSize.Fit(window)
      UI.Place(window, "window", 0, 40)

      if TP.AtAuction() and AuctionFrame and AuctionFrame:IsShown() and AuctionFrameTab1 then
        AuctionFrameTab_OnClick(AuctionFrameTab1)
      end
    end
  end)
  window:SetScript("OnUpdate", function(_, elapsed)
    if window.folded then
      return Small(elapsed)
    end

    local asked = false

    clock = clock + elapsed

    for _, popup in ipairs(UI.asking) do
      asked = asked or popup:IsShown() and true
    end

    UI.Show(window.shade, asked)

    if window.cheer.till and GetTime() > window.cheer.till then
      window.cheer.till = nil
      window.cheer:Hide()
    end

    if window.strip.till and GetTime() > window.strip.till then
      window.strip.till = nil
      window.strip:Hide()
    end

    UI.Show(window.footer, not window.strip:IsShown())
    window.aside:Look(not window.strip:IsShown())

    if Due(window, clock) then
      clock = 0
      Refresh()
    end
  end)
end

-- shows a page
function TP.Go(name)
  name = Real(name)

  if not pages[name] or pages[name].secret and not TP.Tester() then
    return
  end

  TP.Step("page", name)

  if not pages[name] then
    return
  elseif TP.IsOut(name) then
    -- it has a window of its own
    outs[name]:Fold(false)
    outs[name]:Raise()

    if pages[name].show then
      TP.Safe(pages[name].show)
    end

    return
  end

  if not window then
    Build()
    ShowHost()
  end

  if current and current ~= name and pages[current].frame then
    pages[current].frame:Hide()

    if pages[current].hide then
      TP.Safe(pages[current].hide)
    end
  end

  local page = Built(name)

  current = name
  window:Fold(false)
  page.frame:Show()
  window:Show()

  if page.show then
    TP.Safe(page.show)
  end

  -- the tab below the auction house belongs to the page
  if docked then
    for _, tab in ipairs(tabs) do
      if tab.page == (BELONGS[name] or name) then
        PanelTemplates_SetTab(AuctionFrame, tab:GetID())
      end
    end
  end

  window.seen, window.loot, clock = news, loot, 0
  Refresh()
  window.asked = nil
  TP.Safe(Stretch, window, page)

  if TP.opt.guide and not guided and not TP.Walking() then
    guided = true
    TP.Welcome()
  end
end

function TP.Close()
  if window then
    window:Hide()
  end
end

-- At the auction house

-- the pages that are about auctions
local HOUSE = { sell = true, mine = true, clean = true, buy = true, quests = true, deals = true, affixes = true, tomes = true, ranks = true }
local WAIT = 1.6                        -- seconds for the server to open the auction house
local knock                             -- { page, done } while it's on its way for this panel
local ours = false                      -- the panel has opened it, so it also closes it

-- the auction house is there, or it can't be opened: the page, and what should happen on it
local function Enter(page, done)
  TP.Go(page)

  if done then
    TP.Safe(done)
  end
end

-- Shows a page at the auction house. When that isn't open, the Toolbelt opens it first, and the panel comes with it, so that nothing jumps around. Without the Toolbelt's
-- one it's just the page, or other instead. done: runs when the page is there, wherever that is.
function TP.GoHouse(page, done, other)
  if knock then
    knock.page, knock.done, knock.other = page, done, other
    return
  end

  local ok, _, rest = false, nil, nil

  if TP.AtAuction() then
    -- put away by hand before: on top of the game's window again
    if not docked and tabs[1] and AuctionFrame and AuctionFrame:IsShown() then
      AuctionFrameTab_OnClick(tabs[1])
    end

    return Enter(page, done)
  elseif TP.Owns("auction") then
    ok, _, rest = TP.OpenPart("auction", true)
  end

  if ok then
    local mine = { page = page, done = done, other = other }

    knock = mine
    TP.After(WAIT, function()
      if knock == mine then
        knock = nil
        Enter(mine.other or mine.page, mine.done)
      end
    end)
    return
  end

  Enter(not rest and other or page, done)

  -- it was only too soon after the last time: the auction house comes a moment later, if you're still there
  if rest then
    TP.After(rest, function()
      if TP.Current() == page and not TP.AtAuction() and TP.OpenPart("auction", true) then
        ours = true
      end
    end)
  end
end

-- Is something open that the auction house would push off the screen? The game only ever keeps one of them.
local function Busy()
  for _, name in ipairs({ "BankFrame", "GuildBankFrame", "MailFrame", "MerchantFrame", "TradeFrame" }) do
    if _G[name] and _G[name]:IsShown() then
      return true
    end
  end

  -- the mailbox and the bank have no window of the game's any more, see Mail.lua and PageBag.lua
  return TP.AtMail() or TP.AtBank()
end

-- Opens the panel, on a page if you want. Everything that's about auctions comes with the auction house, if you own the Toolbelt's one and haven't switched that off.
-- other: the page for somebody who can't open it from here, or nil for the one that you've been on.
function TP.OpenUp(name, done, other)
  if name and not HOUSE[name] or not TP.opt.house or not name and Busy() then
    return Enter(name or other or current or "home", done)
  end

  TP.GoHouse(name or HOUSE[current or ""] and current or "buy", done, name or other or current or "home")
end

function TP.Toggle(name)
  if window and window:IsShown() and not window.folded and (not name or current == name) then
    if docked and ours then
      Leave()
    end

    TP.Close()
  else
    TP.OpenUp(name)
  end
end

local function Dock(name)
  docked = true
  TP.Go(name)
  MooSize.Fit(window)
  Attach()
  TP.Safe(Stretch, window, pages[current])
  window.face:Fit()
  TP.Changed()
end

function TP.Docked()
  return docked
end

-- Something else has pushed this panel off the screen: back to its page. house: the auction house was open, too. If that's gone, the Toolbelt
-- opens it again, and it needs a moment between two things.
local coming                            -- { page, at } while the auction house is on its way back
local shutAt = -99                      -- when the auction house was closed for the last time

function TP.ComeBack(page, house)
  local there, now = TP.AtAuction(), GetTime()

  if house and TP.Owns("auction") then
    TP.After(2.7, function()
      -- the bank can also close it a moment later. After that it was you.
      if not TP.AtAuction() and (not there or shutAt - now < 1.5) then
        coming = page and { page = page, at = GetTime() } or nil
        TP.OpenPart("auction")
      end
    end)
  end

  if page and (TP.Current() ~= page or forced) then
    TP.Go(page)
  end
end

-- To the Toolbelt's auction house for a moment, and nobody sees anything of it: run(back) does something there, and back(...) closes it again. It's for MooMoney, while somebody is out farming. When the
-- auction house is open anyway, it stays open. Then done(...). Returns false and why not, and in how many seconds it can.
local trip                              -- { at, shown = the game has said that it's open, meant = you've opened it yourself in the meantime }

function TP.HouseTrip(run, done)
  if trip then
    return false, "One moment, something is already on its way."
  elseif TP.AtAuction() then
    run(done)
    return true
  end

  local ok, why, wait = TP.OpenPart("auction", true)

  if not ok then
    return false, why, wait
  end

  local mine = { at = GetTime() }

  trip = mine
  -- its window must be there, because other addons ask for it as soon as they hear of an auction house, but nobody shows it
  UIParent:UnregisterEvent("AUCTION_HOUSE_SHOW")

  if not AuctionFrame and type(AuctionFrame_LoadUI) == "function" then
    TP.Safe(AuctionFrame_LoadUI)
  end

  TP.Wait(8, function()
    return TP.AtAuction() or nil
  end, function(there)
    UIParent:RegisterEvent("AUCTION_HOUSE_SHOW")

    if not there then
      trip = nil
      return done(false, "The auction house didn't open.")
    end

    run(function(...)
      trip = nil

      if TP.AtAuction() and not mine.meant then
        CloseAuctionHouse()
      end

      done(...)
    end)
  end)

  return true
end

-- is it open only for such a trip?
function TP.HouseTripping()
  return trip ~= nil and not trip.meant
end

-- three tabs next to the game's own ones
local function AddTabs()
  for _, one in ipairs({ { "sell", "Moo: Sell" }, { "buy", "Moo: Buy" }, { "tomes", "Moo: Tomes" } }) do
    local number = (AuctionFrame.numTabs or 3) + 1
    local tab = CreateFrame("Button", "AuctionFrameTab" .. number, AuctionFrame, "AuctionTabTemplate")

    tab:SetID(number)
    tab:SetText(one[2])
    PanelTemplates_TabResize(tab, 0)    -- a tab only does that by itself when its window opens, and this one is open already
    tab:SetPoint("LEFT", _G["AuctionFrameTab" .. number - 1], "RIGHT", -8, 0)
    tab.page = one[1]
    PanelTemplates_SetNumTabs(AuctionFrame, number)
    PanelTemplates_EnableTab(AuctionFrame, number)
    tabs[#tabs + 1] = tab
  end

  hooksecurefunc("AuctionFrameTab_OnClick", function(self)
    if quietly or away then
      return
    end

    for _, tab in ipairs(tabs) do
      if self == tab or self and self.GetID and self:GetID() == tab:GetID() then
        Dock(tab.page)
        return
      end
    end

    -- one of the others: this panel makes room
    if docked then
      Undock()
      TP.Close()
      MooSize.Fit(window)
    end
  end)
end

TP.On("AUCTION_HOUSE_SHOW", function()
  openedAt = GetTime()

  if trip and not trip.shown then
    trip.shown = true
    TP.Changed()
    return
  elseif trip and not trip.meant then
    -- a second one: that was your own click, so it stays open and shows
    trip.meant = true
  end

  if away and GetTime() - called < 2 * LATE then
    -- the Toolbelt has opened it for the background, so nobody sees anything of it
    called, returning = -99, nil
    HideHouse()
    TP.After(0, function()
      if away then
        HideHouse()
        TP.LassoGo()
      end
    end)
    TP.Changed()
    return
  elseif away then
    -- you've gone to an auctioneer, or it's your click on the Toolbelt
    Forget()
  end

  -- the game builds its window with the same event
  TP.After(0, function()
    if not TP.AtAuction() or not AuctionFrame or not AuctionFrame:IsShown() then
      return
    end

    local page = coming and GetTime() - coming.at < 12 and coming.page or nil
    local guest = knock

    coming, knock = nil, nil
    ours = guest ~= nil or ours

    if #tabs == 0 then
      AddTabs()
      FreeHouse()
      KeepOpen()
    end

    local was = window and window:IsShown() and current or nil

    if TP.opt.first or was or guest then
      AuctionFrameTab_OnClick(tabs[was == "tomes" and 3 or (was == "buy" or was == "affixes") and 2 or 1])
    end

    page = guest and guest.page or page or HOUSE[was or ""] and was

    if page and docked then
      Enter(page, guest and guest.done)
    end

    TP.LassoGo()
  end)
end)

TP.On("AUCTION_HOUSE_CLOSED", function()
  shutAt, ours = GetTime(), false

  if away and window then
    Lost()
  elseif docked and window then
    TP.Close()
  end
end)

-- The button at the minimap

local button

local function Place()
  local angle = math.rad(TP.opt.angle or 200)

  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(angle), 80 * math.sin(angle))
end

function TP.SetButton(on)
  if on and not button then
    button = CreateFrame("Button", "TradesmanPanelButton", Minimap)
    button:SetWidth(31)
    button:SetHeight(31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    local icon = button:CreateTexture(nil, "BACKGROUND")

    icon:SetTexture(ART .. "Icon")
    icon:SetWidth(20)
    icon:SetHeight(20)
    icon:SetPoint("CENTER", 0, 1)

    local ring = button:CreateTexture(nil, "OVERLAY")

    ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    ring:SetWidth(53)
    ring:SetHeight(53)
    ring:SetPoint("TOPLEFT")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button:SetScript("OnClick", function(_, which) TP.Toggle(which == "RightButton" and "tomes" or nil) end)
    button:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local x, y = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        local mx, my = Minimap:GetCenter()

        TP.opt.angle = math.deg(math.atan2(y / scale - my, x / scale - mx))
        Place()
      end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    UI.Tip(button, "Moophisto's Tradesman Panel", function()
      local _, sum = TP.Everybody()

      return format("Left-click: open or close it.\nRight-click: TomeSearch.\n\nAll your gold: %s", TP.Money(sum))
    end)
    Place()
  end

  if button then
    UI.Show(button, on)
  end
end

-- Commands

local WORDS = { sell = "sell", buy = "buy", affix = "affixes", affixes = "affixes", tome = "tomes", tomes = "tomes", tomesearch = "tomes", tomeranks = "ranks", mine = "mine",
  auctions = "mine", mail = "mail", gold = "gold", bank = "bank", piggy = "bank", clean = "clean", deals = "deals", deal = "deals", settings = "settings",
  options = "settings", home = "home", quests = "quests", quest = "quests", contracts = "quests",
  services = "services", service = "services", market = "market", dp = "market", requests = "market", crafts = "crafts", craft = "crafts", professions = "crafts", profession = "crafts",
  storage = "storage", items = "storage", players = "peers", player = "peers", wtb = "peers", wts = "peers", trades = "peers", auto = "auto", autosell = "auto",
  disenchant = "auto", dust = "auto", violet = "auto" }

SLASH_TRADESMAN1 = "/mtp"
SLASH_TRADESMAN2 = "/tradesman"
SLASH_TRADESMAN3 = "/tman"

SlashCmdList.TRADESMAN = function(text)
  local word = lower(strtrim(text or ""))

  if word == "dalaran" then
    TP.Travel()
  elseif word == "walkthrough" or word == "walk" or word == "tour" then
    TP.Walkthrough()
  elseif word == "" then
    TP.Toggle()
  elseif word == "help" or word == "guide" or word == "?" then
    TP.Guide()
  elseif word == "sort" then
    TP.ShowSort()
  elseif word == "bell" then
    MooRing:Open()
  elseif word == "bag" or word == "bags" or word == "onebag" then
    TP.ToggleBag()
  elseif word == "orders" or word == "order" then
    TP.GoOrders()
  elseif word == "shopping" or word == "list" then
    TP.ShowShopping()
  elseif word == "queue" then
    TP.ShowQueue(true)
    TP.Go("crafts")
  elseif word == "artisan" or word == "tormented" or word == "torment" then
    TP.ShowArtisan()
    TP.Go("crafts")
  elseif word == "dailies" or word == "daily" then
    TP.ShowDailies()
    TP.Go("crafts")
  elseif word == "cooldowns" or word == "cooldown" or word == "transmute" or word == "transmutes" or word == "prospect" or word == "mill" then
    TP.ShowCooldowns()
    TP.Go("crafts")
  elseif word == "reagents" or word == "reagent" or word == "farm" or word == "track" or word == "materials" then
    TP.ShowReagents(word == "track" and word or nil)
    TP.Go("crafts")
  elseif word == "history" or word == "log" or word == "sold" or word == "sales" then
    TP.ShowPast("past", (word == "sold" or word == "sales") and "sold" or nil)
    TP.Go("mine")
  elseif word == "delete" or word == "trash" or word == "moodelete" then
    TP.ShowTrash()
    TP.Go("auto")
  elseif word == "money" or word == "moomoney" or word == "farming" then
    TP.MooMoney.Command()
  elseif word == "expired" or word == "returns" then
    TP.Returns.Click()
  elseif word == "tip" then
    MooHerd:Tip()
  elseif word == "bug" or word == "bugs" or word == "idea" or word == "ideas" then
    MooHerd:Ideas()
  elseif WORDS[word] then
    TP.OpenUp(WORDS[word])
  else
    TP.Say("/mtp opens the panel, /mtp help explains the page that you're on, and /mtp walkthrough shows you everything step by step. You can add a page: sell, buy, "
      .. "auctions, history, affixes, tomesearch, tomeranks, quests, professions, dailies, queue, cooldowns, reagents, artisan, mail, piggy, bag, gold, storage, clean, auto, deals, dp, orders, players, services or settings. "
      .. "/mtp dalaran takes you there, /mtp expired sells to a vendor what nobody wanted at the auction house, and /mtp delete has the list of what gets deleted.")
  end
end

TP.OnStart(function()
  TP.SetButton(TP.opt.button)
end)
