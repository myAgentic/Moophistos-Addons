-- The windows. Every module has a simple one of its own, with nothing around it, and several can be open at once. "All modules" in each of them brings up the overview: one window with a menu at
-- the left, a door for every part of Bull Necessities, and Moophisto on top. It's remembered which of the two you like. The pages are in the files that start with "Page", and a page is always in the
-- window where it was opened last. The overview is as wide as the window of Moophisto's Tradesman Panel and ten units higher, for the line at the bottom, because that one takes its place when its door is clicked, see Panel.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI = BN.UI
local format, gsub, lower, match = string.format, string.gsub, string.lower, string.match

local FOOT = 24                         -- how high the line at the bottom is, below the page
local WIDTH, HEIGHT = 832, 420 + FOOT
local TORMENT = 104                    -- how wide the button with your Torment is
local WALK, ALL, STOP = 80, 84, 54      -- and the ones for the walkthroughs, for the overview, and to stop what the module is doing
local LEFT, TOP, SIDE = 166, 44, 14     -- where a page begins in the overview, and in a window of its own
local FOLDED, BAR = 372, 42             -- its size when it's folded up
local MENU, NEXT, LAST = 146, 29, 418   -- how wide the menu is, how far it is from one door to the next, and where the last one has to end: with more than twelve they move closer together
local LEAST = 20                        -- but not closer than that, then the menu scrolls

BN.WIDE, BN.HIGH = 652, HEIGHT - TOP - FOOT

local rooms = {}                        -- the windows: "all" is the overview, the others have the name of their page
local pages, order = {}, {}
local last = "routes"                   -- the page that was opened last
local drawing                           -- the window whose page is being refreshed
local again                             -- the pages whose windows were closed together

-- A page: { name, title, plain = what that is, second = the title goes on in the second line, short and rest = how a long title is split up in the menu, moo = the place of its picture in Moos.tga, hat = what
-- Moophisto wears there, build(frame), refresh(), show(), running() = is something of it on right now, go() = its door leads
-- big = { width, height }: it has no door in the menu, and always a window of its own that's as large as that, label = its title then, go() = its door leads
-- out of this window, and it returns false when it can't, open() = does the window that it leads to show it right now, shut() closes that one, parts() = what a walkthrough can point at }
function BN.Page(page)
  pages[page.name] = page

  if page.title then
    local place = #order + 1

    -- behind: its door comes right after that one
    for index, one in ipairs(order) do
      place = one.name == page.behind and index + 1 or place
    end

    table.insert(order, place, page)
  end
end

function BN.HasPage(name)
  return pages[name] ~= nil
end

-- all that have a door in the menu, in their order: the modules
function BN.AllPages()
  return order
end

-- the same without those that are switched off, see Switch.lua
function BN.Pages()
  local list = {}

  for _, page in ipairs(order) do
    -- somebody who learns it bit by bit only sees those whose time has come, see School.lua
    list[#list + 1] = BN.Switch.On(page.name) and not BN.School.Holds(page.name) and page or nil
  end

  return list
end

-- the page to begin with: the one that you've been on, or the first module that's on
local function Usual()
  if pages[last] and BN.Switch.On(last) then
    return last
  end

  local first

  -- The school is only the first one for those who want to learn. And in one window with all modules it's one that has no window of its own.
  for _, page in ipairs(BN.Pages()) do
    if not first and (page.name ~= "school" or BN.School.Mode() and BN.School.Mode() ~= "off") and not (page.big and BN.opt.overview) then
      first = page
    end
  end

  return first and first.name or "settings"
end

local function Open(window)
  return window ~= nil and window:IsShown() and not window.folded and true or false
end

-- the window in front of all others, or the one that the mouse is on when several are open
local function Front()
  local front, under

  for _, window in pairs(rooms) do
    if window:IsShown() then
      if not front or window:GetFrameLevel() > front:GetFrameLevel() then
        front = window
      end

      if MouseIsOver(window) and (not under or window:GetFrameLevel() > under:GetFrameLevel()) then
        under = window
      end
    end
  end

  return under or front, under
end

-- the window that shows a page right now, or nil. folded: also when it's folded up.
function BN.WindowOf(name, folded)
  local window = pages[name] and pages[name].window

  return (Open(window) or folded and window and window:IsShown()) and window.page == name and window or nil
end

function BN.PageOpen(name)
  return BN.WindowOf(name) ~= nil or name == "shared" and BN.WindowOf("tomes") ~= nil and BN.TomesView and BN.TomesView() == "shared" or name == "prestige" and BN.WindowOf("stable") ~= nil
    and BN.Stable.Tab() == "prestige" or false
end

-- is its window there, even when it's folded up?
function BN.PageThere(name)
  local window = pages[name] and pages[name].window

  return window ~= nil and window:IsShown() and window.page == name and true or false
end

function BN.PageOf(name)
  return pages[name]
end

-- has something gone wrong with what's on it?
function BN.PageBroken(name)
  return BN.PageThere(name) and pages[name].broken or false
end

-- is the overview open?
function BN.OverviewShown()
  return Open(rooms.all)
end

-- a window that lies over this frame. above: how far Moophisto stands out on top of the overview.
function BN.WindowOver(frame, above)
  local left, low, right, top = MooSize.Rect(frame)

  for _, window in pairs(rooms) do
    local one, two, three, four = MooSize.Rect(window)

    if Open(window) and left and one and right > one and left < three and low < four + (window.face and (above or 0) * MooSize.K(window) or 0) and top > two then
      return window
    end
  end
end

local function Doors(window)
  for _, one in ipairs(order) do
    local open = one.name == window.page
    local on = one.running and one.running()

    UI.Show(one.tab.back, open)
    MooSkin.Ink(one.tab.label, open and "goldink" or "ink")
    UI.Show(one.tab.line, open)
    UI.Show(one.tab.on, on)

    -- what it is can change, for example at level 80
    local plain = one.second or one.rest or one.plain or ""

    if one.tab.says ~= plain then
      one.tab.says = plain
      one.tab.plain:SetText(plain)
    end

    -- something new: a number instead of the dot
    local count = one.badge and one.badge() or 0

    UI.Show(one.tab.badge, count > 0)
    one.tab.count:SetText(count > 0 and (count > 99 and "99" or count) or "")
  end
end

-- A page that can't be shown: what one can do instead of looking at an empty window. Whoever has read it can put it away until the next login.
local function Explain(window, page)
  local card = window.trouble
  local bad = (page.failed or page.broken) and not page.fine

  if not card and bad then
    card = CreateFrame("Frame", nil, window.body)
    window.trouble = card
    card:SetWidth(400)
    card:SetHeight(132)
    card:EnableMouse(true)
    UI.Fill(card, 0.13, 0.07, 0.07, 1)
    UI.Edge(card, 1)
    UI.Line(card, "GameFontNormal", 16, -14, 368, "CENTER"):SetText("This page has a problem")
    card.text = UI.Label(card, "GameFontHighlightSmall", 16, -36, 368, "CENTER")
    card.report = UI.Button(card, "Send a report", 16, -96, 176, function() MooHerd:Ideas() end, "main", 24)
    card.theirs = UI.Button(card, "", 200, -96, 184, function(self)
      if self.page and BN.Switch.Theirs then
        BN.Switch.Theirs(self.page)
      else
        pages[window.page].fine = true
      end
    end, "plain", 24)
  end

  if not card then
    return
  end

  if bad then
    local whose

    for _, one in ipairs(BN.Switch.WINDOWS or {}) do
      whose = whose or one[1] == page.name and one[5] and one[3] or nil
    end

    card:SetFrameLevel(window.body:GetFrameLevel() + 40)
    card:SetPoint("CENTER", window.body, "CENTER", 0, page.failed and 20 or -60)
    card.text:SetText(BN.Tongue("An error keeps it from showing everything. The report says what, and Moophisto can fix it with that.") ..
      (whose and " " .. BN.Tongue(whose == "Ebonhold's" and "Until then Ebonhold's own window does the same." or "Until then the game's own window does the same.") or ""))
    card.theirs.page = whose and page.name or nil
    card.theirs:Words(whose == "Ebonhold's" and "Ebonhold's window" or whose and "The game's window" or "Hide this")
  end

  UI.Show(card, bad)
end

local Stretch

local function Draw()
  for key, window in pairs(rooms) do
    local page = pages[window.page]

    if Open(window) and page then
      drawing = window

      if key == "all" then
        Doors(window)
        window.face:Wear(page.hat)
      end

      window:Foot()
      window.wheel:Look(window.page == "settings" and "on" or "quiet")
      window:Halts(BN.Halt.List(window.page)[1] ~= nil)

      if window.ask then
        UI.Show(window.ask, BN.CanAskHerd())
      end

      page.broken = page.refresh and not BN.Safe(page.refresh) or false

      -- what a page has only made now takes part in a longer window, too, and a page can get its first list later than itself
      if window.extra > 0 and not page.long then
        MooLong.Fresh(page.frame)
      elseif not window.longer:IsShown() and GetTime() - (window.asked or 0) > 1 then
        window.asked = GetTime()
        BN.Safe(Stretch, window)
      end

      if page.failed or page.broken then
        window.note:SetText(UI.EMBER .. BN.Tongue("Something is missing here. \"Ideas or bugs?\" says what.") .. "|r")
      end

      Explain(window, page)

    end
  end

  drawing = nil
end

-- the line at the bottom, in the middle: what a page says about itself
function BN.HeadLine(text)
  local window = drawing or Front()

  if window then
    window.note:SetText(text)
  end
end

local Make

local function Room(key)
  if not rooms[key] then
    rooms[key] = Make(key)

    if key == "all" then
      BN.LayoutDoors()
    end
  end

  return rooms[key]
end

-- the place of a page in its window
local function Seat(page, window)
  page.window = window
  page.frame:ClearAllPoints()
  page.frame:SetPoint("TOPLEFT", window.body, "TOPLEFT", window.key == "all" and LEFT or SIDE, -TOP)
  MooSize.Lift(page.frame)
  page.frame:Show()
end

-- Longer windows: the tab under each of them makes its lists longer, see Long.lua. A page without a list has none, and in its window everything is as high as always.

-- how much longer it could be, with its upper edge there
local function Depth(window, top)
  return math.max(0, top - window.high - 14)
end

function Stretch(window, extra)
  local page = pages[window.page]

  if not page or not page.frame or page.failed then
    return
  end

  extra = math.max(0, math.min(extra or tonumber(BN.Place("long_" .. window.place)) or 0, Depth(window, UIParent:GetHeight() / MooSize.K(window))))

  -- whispers fit themselves into their room
  local can = page.long and page.long(extra) or not page.long and MooLong.Set(page.frame, extra)

  UI.Show(window.longer, can)
  extra = can and extra or 0

  if extra == window.extra then
    return
  end

  local left, top = window:GetLeft(), window:GetTop()

  window.extra, window.full[2] = extra, window.high + extra
  window.body:SetHeight(window.high + extra)

  -- it hangs down from its upper edge
  if not window.folded then
    window:SetHeight(window.high + extra)

    if left then
      window:ClearAllPoints()
      window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end

    window:Paper()
  end
end

-- puts a page into a window. It leaves the one that it was in, and that one closes.
local function Enter(window, name, more)
  local page = pages[name] or pages[window.page]
  local before = page.window

  if before and before ~= window and before.page == page.name then
    before:Hide()
  end

  window.page, last = page.name, page.big and last or page.name

  -- under headings the one that it belongs to unfolds
  if window == rooms.all and BN.Heads.On() and BN.Heads.Open() ~= BN.Heads.Of(page.name) then
    BN.Heads.Unfold(BN.Heads.Of(page.name), true)
  end

  for _, one in pairs(pages) do
    if one.frame and one.window == window then
      UI.Show(one.frame, one == page)
    end
  end

  if not page.frame then
    page.frame = CreateFrame("Frame", nil, window.body)
    page.frame:SetWidth(page.big and page.big[1] - 2 * SIDE or BN.WIDE)
    page.frame:SetHeight(page.big and page.big[2] - TOP - 14 or BN.HIGH)
    -- Its place comes first. A page without one is an empty window: that's what players saw when something went wrong with one single button while it was built.
    Seat(page, window)
    page.failed = not BN.Safe(page.build, page.frame) or nil
  end

  if page.frame:GetParent() ~= window.body then
    MooSize.Under(page.frame, window.body)
  end

  -- in the long list it may be further down
  if window == rooms.all and window.slide and not BN.Heads.On() then
    BN.LayoutDoors()
  end

  Seat(page, window)
  -- a page without a line of its own doesn't keep the one of the page before
  window.note:SetText("")

  if page.show then
    BN.Safe(page.show, more)
  end

  BN.Safe(Stretch, window)
  window.asked = nil
  BN.Changed()
  -- a small dot for who's new here
  BN.Tour:Offer(window.page, window.walk)
end

function BN.OpenPage(name, more)
  local page = pages[name] or pages[Usual()]

  BN.CloseGuide()
  BN.Step("page", page.name)

  if not BN.ready or BN.Switch.Blocks(page.name, function() BN.OpenPage(page.name, more) end) then
    return
  end

  -- whoever opens it wants to have it
  BN.School.Join(page.name)

  if not (page.go and page.go(more)) then
    local window = Room(BN.opt.overview and not page.big and "all" or page.name)

    window:Show()
    window:Fold(false)
    window:Raise()
    Enter(window, page.name, more)
  end
end

-- something has moved above the window: does Moophisto still have room there?
function BN.FitWindow()
  if Open(rooms.all) then
    rooms.all.face:Fit()
  end
end

-- the page that you've been on
function BN.LastPage()
  return last
end

-- where the overview is: its middle, in the units of the screen, for a window that takes its place. BN.PlaceWindow(x, y) puts it there.
function BN.WindowPlace()
  if BN.opt.overview and rooms.all then
    local x, y = UI.Middle(rooms.all)
    local k = MooSize.K(rooms.all)

    return x and x * k, y and y * k
  end
end

function BN.PlaceWindow(x, y)
  local window = BN.WindowOf(last)

  if window and x and y then
    local k = MooSize.K(window)

    window:Fold(false)
    window:ClearAllPoints()
    window:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / k, y / k - window.extra / 2)

    if window.face then
      window.face:Fit()
    end
  end
end

-- Closes the window with the button that you've just clicked. When that was somewhere else all of them close, or with only none.
function BN.CloseWindow(only)
  local _, under = Front()

  for _, window in pairs(rooms) do
    if window == under or not under and not only then
      window:Hide()
    end
  end
end

-- closes only the window with this page
function BN.ClosePage(name)
  if BN.WindowOf(name) then
    BN.WindowOf(name):Hide()
  end
end

-- has somebody clicked on the cross of its window since then, or gone to another page in it?
function BN.ClosedByHand(name, since)
  local window = pages[name] and pages[name].window

  return window ~= nil and ((window.byHand or 0) >= since or window:IsShown() and window.page ~= name)
end

-- A window that has got lost comes back to the middle of the screen, in its usual size.
function BN.ResetWindow(name)
  local window = pages[name] and pages[name].window

  if window then
    BN.SetPlace("big_" .. window.place, nil)
    BN.SetPlace("long_" .. window.place, nil)
    BN.SetPlace(window.place, nil)
    Stretch(window, 0)
    window:SetAlpha(1)
    MooSize.Refresh()
    UI.Place(window, window.place, 0, 16)
  end
end

-- the window of another addon opens in the place of the overview. The windows with one module stay where they are.
function BN.MakeWay()
  if rooms.all then
    rooms.all:Hide()
  end
end

-- Everything in one window with the menu, or each module in one of its own. The page that you're on stays where it is.
function BN.SetOverview(on, window)
  local from = window or Front()
  local page = from and (pages[from.page] and pages[from.page].big and last or from.page)
  local left, _, _, top

  if from then
    left, _, _, top = MooSize.Rect(from)
  end

  BN.opt.overview = on and true or false

  if not page then
    BN.Changed()
    return
  end

  local x = left and left + from.left * MooSize.K(from)

  from:Hide()
  BN.OpenPage(page)

  local window = BN.WindowOf(page)

  if window and x then
    local k = MooSize.K(window)

    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.max(4, x / k - window.left), top / k)

    if window.face then
      window.face:Fit()
    end
  end
end

-- is one of its windows open?
function BN.AnyOpen()
  for _, window in pairs(rooms) do
    if Open(window) then
      return true
    end
  end

  return false
end

-- Opens and closes: everything that was open comes back together.
function BN.Toggle()
  local open = {}

  for _, window in pairs(rooms) do
    if Open(window) then
      open[#open + 1] = window.page
    end
  end

  if open[1] then
    again = open

    for _, window in pairs(rooms) do
      window:Hide()
    end

    return
  end

  -- the bar is the way to everything, so it's there, too
  if not BN.opt.overview then
    BN.Modules.Unfold()
  end

  local list = not BN.opt.overview and again or { pages[BN.Mode() or ""] and BN.Mode() or Usual() }

  for _, name in ipairs(list) do
    -- one of them may have been switched off meanwhile
    if BN.Switch.On(name) then
      BN.OpenPage(name)
    end
  end
end

-- the way back from the windows of the other addons: to the overview, in their place
function BN.OpenOverview(x, y)
  BN.opt.overview = true
  BN.OpenPage(Usual())
  BN.PlaceWindow(x, y)
end

local HEADING, ROOMY = 24, 33          -- under headings: how high one of them is, and the most that a door gets

-- one door of the menu: place = how far down, far = how much room it has. slim: there's a bar at the right
local function PutDoor(tab, page, place, far, slim)
  -- a gap of two pixels, and with many of them only one
  local high = far - (far > 26 and 2 or 1)
  -- with room for two lines each says what it is. With many of them there's only the name, and the tooltip has the rest.
  local both = high > 25

  tab:ClearAllPoints()
  tab:SetPoint("TOPLEFT", 10, -TOP - place)
  tab:SetHeight(high)
  tab.line:SetPoint("TOPLEFT", 0, both and -6 or -2)
  tab.line:SetPoint("BOTTOMLEFT", 0, both and 6 or 2)
  tab.icon:SetWidth(high - 2)
  tab.icon:SetHeight(high - 2)
  tab.icon:SetPoint("TOPLEFT", 5, -1)
  -- first the letters, then the word: a smaller size from the last time may not have worked. Another font brings its own alignment
  tab.label:SetFontObject(MooSize.Font("GameFontNormal"))
  tab.label:SetText(not both and page.second or page.short or page.title)
  tab.label:SetWidth(0)
  tab:SetWidth(MENU - (slim and 10 or 0))
  UI.Corner(tab.on, -5, -5)
  UI.Corner(tab.badge, -4, both and -4 or -math.floor((high - 13) / 2))
  UI.Corner(tab.count, -4, both and -5 or -math.floor((high - 11) / 2))

  -- in other languages some names are longer
  if tab.label:GetStringWidth() > MENU - 39 then
    tab.label:SetFontObject(MooSize.Font("GameFontNormalSmall"))

    local file, size, flags = tab.label:GetFont()

    if file and tab.label:GetStringWidth() > MENU - 39 then
      tab.label:SetFont(file, size - 1, flags)
    end
  end

  tab.label:SetWidth(MENU - 39)
  tab.label:SetJustifyH("LEFT")
  tab.label:ClearAllPoints()
  tab.label:SetPoint("TOPLEFT", 37, both and -1 or -math.floor((high - 13) / 2))
  tab.plain:ClearAllPoints()
  tab.plain:SetPoint("TOPLEFT", 37, -math.min(17, high - 12))
  UI.Show(tab.plain, both)
end

-- a heading of the menu, see Heads.lua
local function Heading(body, head)
  local button = CreateFrame("Button", nil, body)

  button:SetWidth(MENU)
  button:SetHeight(HEADING - 2)
  button.label = UI.Line(button, "GameFontNormalSmall", 8, -5, MENU - 44)
  button.label:SetText(head[2])
  MooSkin.Ink(button.label, "soft")
  button.count = UI.Line(button, "GameFontHighlightSmall", MENU - 40, -5, 18, "RIGHT")
  button.count:SetTextColor(0.7, 0.64, 0.72)
  button.sign = UI.Art(button, "Down", MENU - 18, -6, 10, 10, "OVERLAY")
  button.sign:SetVertexColor(0.5, 0.5, 0.5)
  MooSkin.Fill(UI.Soft(button, "HIGHLIGHT", 5), "veil")
  button:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    BN.Heads.Unfold(head)
  end)
  UI.Tip(button, head[2], head[5])

  return button
end

-- the menu under headings: all of them, and the doors of the one that's unfolded
local function LayoutHeads(body)
  local window, place = rooms.all, 0
  local open, shown = BN.Heads.Open(), 0

  window.heads = window.heads or {}

  for _, head in ipairs(BN.Heads.LIST) do
    shown = shown + (#BN.Heads.Pages(head) > 0 and 1 or 0)
  end

  for _, page in ipairs(order) do
    page.tab:Hide()
  end

  for index, head in ipairs(BN.Heads.LIST) do
    local list = BN.Heads.Pages(head)
    local button = window.heads[index] or Heading(body, head)

    window.heads[index] = button
    UI.Show(button, #list > 0)

    if #list > 0 then
      button:ClearAllPoints()
      button:SetPoint("TOPLEFT", 10, -TOP - place)
      button.count:SetText(#list)
      button.sign:SetTexture(BN.ART .. (head == open and "Minus" or "Down"))
      place = place + HEADING

      if head == open then
        local far = math.min(ROOMY, math.floor((LAST - TOP - shown * HEADING) / #list))

        for _, page in ipairs(list) do
          PutDoor(page.tab, page, place, far)
          page.tab:Show()
          place = place + far
        end
      end
    end
  end
end

-- The doors of the modules that are on, one below the other. With many of them each is a line of its name alone, and the wheel shows the rest.
function BN.LayoutDoors()
  local place, count = 0, #BN.Pages()
  local far = math.max(LEAST, math.min(NEXT, math.floor((LAST - TOP) / math.max(1, count))))

  if rooms.all and rooms.all.torment then
    UI.Show(rooms.all.torment, not BN.School.Holds("torment"))
  end

  if rooms.all and rooms.all.sorted then
    -- nobody needs headings for three modules
    UI.Show(rooms.all.sorted, count > 6)
    rooms.all.sorted.art:SetTexture(BN.ART .. (BN.Heads.On() and "Rows" or "Heads"))
  end

  if rooms.all and rooms.all.doors and BN.Heads.On() then
    rooms.all.slide:Hide()
    LayoutHeads(rooms.all.doors)
    return
  end

  for _, button in ipairs(rooms.all and rooms.all.heads or {}) do
    button:Hide()
  end

  local window = rooms.all
  local room = math.floor((LAST - TOP) / far)

  if window and window.slide then
    local slide = window.slide

    -- the door of the page that's open is there to be seen
    if slide.page ~= window.page then
      slide.page = window.page

      for index, page in ipairs(BN.Pages()) do
        slide.first = page.name == window.page and (index < slide.first and index or index >= slide.first + room and index - room + 1) or slide.first
      end
    end

    slide.most = math.max(1, count - room + 1)
    slide.first = math.max(1, math.min(slide.first, slide.most))
    slide.busy = true
    slide:SetMinMaxValues(1, slide.most)
    UI.Knob(slide, room, count)
    slide:SetValue(slide.first)
    slide.busy = false
    UI.Show(slide, count > room)
  end

  local first, index = window and window.slide and window.slide.first or 1, 0

  for _, page in ipairs(order) do
    local tab = page.tab

    if tab then
      local on = BN.Switch.On(page.name) and not BN.School.Holds(page.name)

      index = index + (on and 1 or 0)
      on = on and index >= first and index < first + room

      if on then
        PutDoor(tab, page, place, far, count > room)
        place = place + far
      end

      UI.Show(tab, on)
    end
  end
end

-- what scrolls the long list: the wheel anywhere over the menu, and a slim bar at its right
local function Slide(window, body)
  local area, slide = CreateFrame("Frame", nil, body), CreateFrame("Slider", nil, body)

  area:SetPoint("TOPLEFT", 10, -TOP)
  area:SetWidth(MENU)
  area:SetHeight(LAST - TOP)
  slide:SetPoint("TOPLEFT", 10 + MENU - 8, -TOP)
  slide:SetWidth(8)
  slide:SetHeight(LAST - TOP)
  slide:SetOrientation("VERTICAL")
  MooSkin.Thumb(slide, BN.ART .. "Thumb")
  slide:GetThumbTexture():SetWidth(8)
  slide:SetValueStep(1)
  slide:SetMinMaxValues(1, 1)
  slide:SetValue(1)
  slide:Hide()
  slide.first, slide.most = 1, 1
  slide:SetScript("OnValueChanged", function(self, value)
    value = BN.Round(value)

    if not self.busy and value ~= self.first then
      self.first = value
      BN.LayoutDoors()
    end
  end)
  area:EnableMouseWheel(true)
  area:SetScript("OnMouseWheel", function(_, turn)
    if slide:IsShown() then
      slide:SetValue(math.max(1, math.min(slide.most, slide.first - turn * 3)))
    end
  end)
  window.slide = slide
end

local function MakeDoors(body)
  for _, page in ipairs(order) do
    local tab = CreateFrame("Button", nil, body)

    tab:SetWidth(MENU)
    -- only the one that's open has a ground. Without lines around each of them the menu is calm.
    tab.back = MooSkin.Fill(UI.Soft(tab, nil, 5), "raised")
    tab.icon = UI.Moo(tab, page.moo, 5, -1, 25)
    tab.label = UI.Line(tab, "GameFontNormal", 37, -2, MENU - 39)
    tab.plain = UI.Line(tab, page.second and "GameFontNormalSmall" or "GameFontHighlightSmall", 37, -14, MENU - 39)
    tab.plain:SetText(page.second or page.rest or page.plain or "")

    if not page.second then
      tab.plain:SetTextColor(0.7, 0.64, 0.72)
    end

    tab.label:SetText(page.short or page.title)
    -- the door that's open: a golden line at its left
    tab.line = tab:CreateTexture(nil, "OVERLAY")
    tab.line:SetTexture(0.93, 0.68, 0.24, 1)
    tab.line:SetPoint("TOPLEFT", 0, -6)
    tab.line:SetPoint("BOTTOMLEFT", 0, 6)
    tab.line:SetWidth(2)
    tab.line:SetHeight(1)
    -- a green dot: this one is running
    tab.on = UI.Art(tab, "Dot", MENU - 13, -5, 8, 8, "OVERLAY")
    tab.on:SetVertexColor(0.5, 0.85, 0.58)
    tab.badge = MooSkin.Fill(UI.Art(tab, "Soft", 0, 0, 18, 13), "gold")
    tab.badge:ClearAllPoints()
    tab.badge:SetPoint("TOPLEFT", MENU - 24, -4)
    tab.badge:SetWidth(18)
    tab.badge:SetHeight(13)
    tab.count = UI.Line(tab, "GameFontHighlightSmall", MENU - 24, -5, 18, "CENTER")
    MooSkin.Ink(tab.count, "ongold")

    MooSkin.Fill(UI.Soft(tab, "HIGHLIGHT", 5), "veil")
    tab:SetScript("OnClick", function()
      PlaySound("igCharacterInfoTab")

      BN.OpenPage(BN.Modules.Door(page))
    end)
    UI.Tip(tab, page.title .. (page.second and " " .. page.second or ""), page.tip)
    page.tab = tab
  end
end

-- a thin line between what's above and the last line of the window
local function Hair(body, x, width)
  local line = body:CreateTexture(nil, "BORDER")

  line:SetPoint("TOPLEFT", body, "BOTTOMLEFT", x, FOOT)
  line:SetWidth(width)
  line:SetHeight(1)
  MooSkin.Hair(line, true)
  MooSkin.Fill(line, "line")
end

-- key: "all" for the overview, or the name of a page
function Make(key)
  local all, page = key == "all", pages[key]
  local wide, high = all and WIDTH or page and page.big and page.big[1] or BN.WIDE + 2 * SIDE, page and page.big and page.big[2] + FOOT - 14 or HEIGHT
  local name = all and "BullNecessitiesWindow" or "BullNecessitiesPage" .. key
  local place = all and "window" or "page_" .. key
  local window = CreateFrame("Frame", name, UIParent)
  local step = 0

  for index, one in ipairs(order) do
    step = one == page and index % 6 or step
  end

  window.key, window.left, window.place = key, all and LEFT or SIDE, place
  window.high, window.extra = high, 0
  window:SetWidth(wide)
  window:SetHeight(high)

  -- a small screen gets a smaller one of those that are bigger than the others
  UI.Sizable(window, place, false, page and page.big and math.min(1, (UIParent:GetWidth() - 16) / wide, (UIParent:GetHeight() - 16) / high) or 1, function(self)
    if self.face then
      self.face:Fit()
    end
  end)
  -- folded up right here it doesn't touch the pointer. Those with one module don't lie exactly on top of each other.
  UI.Place(window, place, all and 0 or step * 26 - 40, all and 16 or 40 - step * 22)
  window:SetFrameStrata("HIGH")
  window:SetToplevel(true)
  UI.Drag(window, place, function(self)
    if self.face then
      self.face:Fit()
    end
  end)
  -- the bar hangs below the window as long as that's open
  window:SetScript("OnShow", function(self)
    if self.face then
      self.face:Fit()
    end

    BN.Changed()
  end)
  window:SetScript("OnHide", BN.Changed)
  UI.Fill(window, 0.085, 0.065, 0.115, 0.985)

  -- contour lines like on a map, the only decoration that there is
  local map = UI.Art(window, "Contours", 0, 0, wide, high, "BACKGROUND")

  map:SetTexCoord(0, math.min(1, wide / 1024), 0, math.min(1, high / 512))
  MooSkin.Fill(map, "paper")
  UI.Edge(window)
  tinsert(UISpecialFrames, name)

  local body = UI.Body(window)
  local title

  MooSize.Corner(window, body, UI.Grip(body, 13))

  if all then
    UI.Art(window, "Icon", 11, -6, 30)
    -- it ends before Moophisto begins
    title = UI.Line(window, "GameFontNormalLarge", 49, -5, 222)
    title:SetText(BN.TITLE)
  else
    if page and page.moo then
      UI.Moo(window, page.moo, 11, -7, 29)
    else
      UI.Art(window, "Icon", 11, -7, 29)
    end

    title = UI.Line(window, "GameFontNormalLarge", 49, -5, 280)
    title:SetText(page and (page.head or page.title and page.title .. (page.second and " " .. page.second or "") or page.label) or "Settings")

    local small = UI.Line(window, "GameFontHighlightSmall", 49, -26, 200)

    small:SetText(page and page.under or BN.TITLE)
    small:SetTextColor(0.7, 0.62, 0.72)
  end

  -- A link to it for the chat: a click on the picture at its head, or a click with Shift anywhere on the head. It can still be dragged there.
  if not all then
    local link = CreateFrame("Button", nil, window)

    link:SetPoint("TOPLEFT", 11, -7)
    link:SetWidth(29)
    link:SetHeight(29)
    link:RegisterForDrag("LeftButton")
    link:SetScript("OnClick", function() BN.LinkTo.Link(window.page) end)

    for _, what in ipairs({ "OnDragStart", "OnDragStop" }) do
      link:SetScript(what, function() window:GetScript(what)(window) end)
    end

    UI.Tip(link, "Show it to somebody", "Click: puts a link to this window into the line that you're writing in the chat. Whoever has this addon clicks on it, is right here, and sees how to get here the next time. "
      .. "A click with Shift anywhere up here does the same.")
    window.link = link
  end

  -- with Shift, see UI.Fold
  window.shift = function(self) BN.LinkTo.Link(self.page) end

  if all and BN.BETA then
    local beta = CreateFrame("Frame", nil, window)

    window.beta, window.title = beta, title
    beta:SetPoint("TOPLEFT", 49, -26)
    beta:SetWidth(34)
    beta:SetHeight(12)
    beta:EnableMouse(true)
    UI.Line(beta, "GameFontHighlightSmall", 0, 0, 40):SetText(UI.EMBER .. BN.BETA .. "|r")
    UI.Tip(beta, "This is a beta", "It's new, and not many players have tried all of it. Does something go wrong? \"Ideas or bugs?\" at the bottom of this window has a text for Moophisto that you can copy.")
  end

  local at = wide - 88

  window.wheel = UI.Button(body, "", at, -9, 22, function(_, button)
    if button == "RightButton" then
      BN.Light()
    elseif window.page ~= "settings" then
      BN.OpenPage("settings")
    elseif all then
      BN.OpenPage(Usual())
    else
      window:Hide()
    end
  end, "quiet", 22)
  UI.Art(window.wheel, "Wheel", 3, -3, 16, 16, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)
  window.wheel:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  UI.Tip(window.wheel, "Settings", "Right-click: bright windows, or dark ones again.")

  if all then
    -- your Torment, and the list with all levels
    at = at - 6 - TORMENT
    window.torment = BN.Torment.Button(body, at, -9, TORMENT, 22)
    at = at - 6 - 22
    window.dots = BN.Modules.Dots(body, at, -9, 22)
  end

  at = at - 6 - 22
  window.seek = BN.Seek.Button(body, at, -9, 22)

  at = at - 6 - WALK
  window.walk = UI.Button(body, "Walkthrough", at, -9, WALK, function() BN.Tour:Menu(window.page) end, "plain", 22)
  UI.Tip(window.walk, function(self) return BN.Tour:IsNew(self) and "New here? Moophisto shows you around." or "Walkthrough" end, "Moophisto shows you this page step by step, or any other one.")

  if all then
    window.face = UI.Face(window, 300, -32, "Click me, and I explain how everything works.", function() BN.ShowGuide() end)
    MakeDoors(body)
    Slide(window, body)
    window.doors = body
    -- the last line of the menu: the way to single windows, and how the menu is sorted
    window.less = UI.Button(body, "Use single windows", 0, 0, MENU - 26, function() BN.SetOverview(false, window) end, "tab", 20)
    window.less:ClearAllPoints()
    window.less:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 10, FOOT - 2)
    window.less.label:SetJustifyH("LEFT")
    window.less.label:SetPoint("TOPLEFT", 8, -4.5)
    UI.Tip(window.less, "Use single windows", "Every module gets a simple window of its own, without this menu. The small bar opens them, and several can be open at once.")
    window.sorted = UI.Button(body, "", 0, 0, 22, function() BN.Heads.Set(not BN.Heads.On()) end, "tab", 20)
    window.sorted:ClearAllPoints()
    window.sorted:SetPoint("TOPLEFT", body, "BOTTOMLEFT", MENU - 12, FOOT - 2)
    window.sorted.art = MooSkin.Fill(UI.Art(window.sorted, "Rows", 5, -4, 12, 12, "OVERLAY"), "soft")
    Hair(body, 10, MENU)
    UI.Tip(window.sorted, function() return BN.Heads.On() and "All in one list" or "Under headings" end, function()
      return BN.Heads.On() and "The menu lists all modules below each other again." or "Five headings, and one of them is unfolded at a time. The small bar on your screen stays as it is."
    end)
  else
    -- help from others, right where one needs it
    at = at - 6 - 22
    window.ask = UI.Button(body, "", at, -9, 22, function() BN.AskHerd(window.page) end, "plain", 22)
    UI.Moo(window.ask, 12, 2, -2, 18, "OVERLAY")
    UI.Tip(window.ask, "Ask The Herd", "Stuck here? This opens the chat with everybody who has this addon, with a link to this window already in the line. You write your question and send it.")
    at = at - 6 - ALL
    window.more = UI.Button(body, "All modules", at, -9, ALL, function() BN.SetOverview(true, window) end, "plain", 22)
    UI.Tip(window.more, "All modules", "The overview: one window with a menu at the left that has everything. Its lowest line brings you back to single windows.")
  end

  -- Only there while there's something to stop, see Switch.lua. In the overview Moophisto sits right next to the walkthrough, so the two share its place.
  at = all and at or at - 6 - STOP
  window.stop = UI.Button(body, "Stop", at, -9, all and WALK - 28 or STOP, function(self)
    if GetTime() - (self.since or 0) >= 0.5 then
      BN.Halt.Run(BN.Halt.List(window.page))
    end
  end, "danger", 22)
  window.stop:Hide()

  if not all then
    -- also folded up it doesn't reach the buttons
    title:SetWidth(math.min(280, at - 57, FOLDED - 62 - 57))
  end

  function window:Halts(on)
    if all and on ~= (self.halts or false) then
      self.walk:ClearAllPoints()
      self.walk:SetPoint("TOPLEFT", at + (on and WALK - 22 or 0), -9)
      self.walk:Wide(on and 22 or WALK, 22)
      self.walk:Words(on and "?" or "Walkthrough")
    end

    -- it comes up where something else was, so a click that was meant for that one doesn't count
    if on and not self.stop:IsShown() then
      self.stop.since = GetTime()
    end

    self.halts = on
    UI.Show(self.stop, on)
  end

  UI.Tip(window.stop, "Stop", function()
    return BN.Speak("Stops: %s.", BN.Halt.Words(BN.Halt.List(window.page))) .. "\n\n" .. BN.Tongue("The module itself stays on. /bull stop ends everything at once, whatever it's from.")
  end)

  -- how to reach Moophisto
  window.footer = MooHerd:Footer(body, "B")
  window.footer:SetPoint("TOPLEFT", body, "BOTTOMLEFT", window.left, FOOT - 5)

  -- the corner that makes the window bigger needs some room, too
  window.footer:SetWidth(wide - window.left - SIDE - 9)
  Hair(body, window.left, wide - window.left - SIDE)
  -- what a page says about itself, between the two
  window.note = UI.Line(body, "GameFontHighlightSmall", 0, 0, 200, "CENTER")
  MooSkin.Ink(window.note, "soft")

  window.footer.tip.color = { 0.5, 0.5, 0.5 }
  window.footer.tip.label:SetTextColor(0.5, 0.5, 0.5)

  -- the line at the bottom: what's in the middle gets the room that the others leave, whatever language they're in and however large they are
  function window:Foot()
    local foot, left = self.footer, 0

    foot:Refresh()

    for _, link in ipairs({ foot.news, foot.tip, foot.ideas }) do
      link:SetWidth(math.max(1, link.label:GetStringWidth()))
    end

    left = foot.news:GetWidth() + (foot.alert:IsShown() and 12 + foot.alert:GetWidth() or 0)

    local room = foot:GetWidth() - foot.tip:GetWidth() - foot.ideas:GetWidth() - 16

    if self.noted ~= left * 2000 + room then
      self.noted = left * 2000 + room
      self.note:ClearAllPoints()
      self.note:SetPoint("LEFT", foot, "LEFT", left + 16, 0)
      self.note:SetWidth(math.max(40, room - left - 32))
    end
  end

  local close = UI.Button(window, "", 0, 0, 22, function()
    window.byHand = GetTime()
    window:Hide()
  end, "quiet", 22)

  UI.Corner(close, -14, -9)
  UI.Tip(close, "Close")
  UI.Art(close, "Cross", 4, -4, 14, 14, "OVERLAY"):SetVertexColor(0.95, 0.88, 0.8)

  function window:Paper()
    map:SetWidth(self:GetWidth())
    map:SetHeight(self:GetHeight())
    map:SetTexCoord(0, math.min(1, self:GetWidth() / 1024), 0, math.min(1, self:GetHeight() / 512))
  end

  UI.Fold(window, FOLDED, BAR, -40, -9, 22, function(folded)
    window:Paper()

    if window.face then
      UI.Show(window.face, not folded)
    end

    if window.face and not folded then
      window.face:Fit()
    end
  end)
  MooLong.Tab(window, body, { speak = BN.Tongue, get = function() return window.extra end, put = function(extra)
    Stretch(window, extra)
    BN.Changed()
  end, keep = function()
    BN.SetPlace("long_" .. place, window.extra > 0 and BN.Round(window.extra) or nil)
    UI.Keep(window, place)
  end, step = function() return MooLong.Step(pages[window.page].frame) end, room = function() return Depth(window, window:GetTop()) end })
  window.longer:Hide()
  window.page = page and key or last
  window:Hide()

  return window
end

-- What a walkthrough can point at: the parts that a page names, and those of its window
function BN.Parts(name)
  local page = pages[name]
  local window = page and page.window
  local menu, others = {}, {}

  for index, one in ipairs(BN.Pages()) do
    menu[index] = one.tab
    others[#others + 1] = one.go and one.tab or nil
  end

  return setmetatable({ page = page and page.frame, line = window and window.key == "all" and page.tab or nil, menu = menu, others = BN.opt.overview and others or BN.Modules.Others(), bar = BN.Modules.Frame(), purse = BN.Purse.Frame(), dots = window and window.dots or BN.Modules.Frame() and BN.Modules.Frame().dots, torment = window and window.torment, wheel = window and
    window.wheel, foot = window and window.footer, walk = window and window.walk, all = window and (window.more or window.less) }, { __index = page and page.parts and page.parts() or nil })
end

-- The walkthroughs, see Walk.lua and Tours.lua

local toured                            -- the window that a walkthrough has opened. It closes again when it goes on to another one.

-- What MooUI has on the screen is no window, but a walkthrough goes there, too: it's a page by this name.
local SCREEN = "screen"

BN.Tour = BN.NewWalk({ name = "BullNecessities", art = BN.ART, hand = "Point", window = function(name)
  return name == SCREEN and BN.MooUI.Root() or BN.WindowOf(name) or Open(rooms.all) and rooms.all or nil
end, top = function(name) return name == SCREEN and 0 or TOP end, shows = function(name)
  -- the page would lie on top of what it's about
  return name == SCREEN and BN.MooUI.Built() and not BN.PageOpen("mooui") or name ~= SCREEN and BN.PageOpen(name)
end, go = function(name)
  if toured and toured ~= name and (not BN.opt.overview or pages[toured] and pages[toured].big) then
    BN.ClosePage(toured)
  end

  toured = name ~= SCREEN and name or nil

  if toured then
    BN.OpenPage(name)
  end
end, title = function(name) return pages[name] and pages[name].title end, parts = function(name) return name == SCREEN and BN.MooUI.Parts() or BN.Parts(name) end, tours = BN.TOURS, seen = function()
  return BN.Under(BN.db, "walked")
end, speak = function(text) return BN.Tongue(text) end, busy = function()
  return BN.GuideOpen() or BN.UI.Asking() or UnitAffectingCombat("player") or BN.opt.first
end, done = function(tour)
  toured = nil
  BN.Cheer()

  if tour.name == "around" then
    BN.Toured()
  end
end })

-- the examples on MooUI's frames go with the walkthrough
local stop = BN.Tour.Stop

function BN.Tour:Stop()
  stop(self)

  if BN.MooUI and not BN.MooUI.moving then
    BN.MooUI.Example(false)
  end
end

-- A walkthrough of a module that's off needs that one back first. The tour begins with the first one that's on.
local start = BN.Tour.Start

-- where the tour begins: with the menu next to it, when that's how somebody wants it
local function First()
  for _, page in ipairs(BN.Pages()) do
    if not (page.big and BN.opt.overview) then
      return page.name
    end
  end

  return "settings"
end

function BN.Tour:Start(name)
  for _, tour in ipairs(BN.TOURS) do
    if tour.name == name and tour.roams then
      tour.page = First()
    elseif tour.name == name and BN.Switch.Blocks(tour.page, function() BN.Tour:Start(name) end) then
      return false
    end
  end

  return start(self, name)
end

-- the ones that have their walkthrough in another addon
function BN.WalkElsewhere(what)
  local other = _G[what == "MooRanks" and "MooRanks" or "MoophistosTradesmanPanel"]

  if type(other) ~= "table" or type(other.Walkthrough) ~= "function" then
    BN.OpenPage(what == "MooRanks" and "ranks" or what)
    return
  end

  BN.MakeWay()
  BN.Safe(other.Walkthrough, what ~= "MooRanks" and what or nil)
end

-- The button at the minimap

local button

local function Rim()
  local angle = math.rad(BN.opt.angle or 205)

  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", 80 * math.cos(angle), 80 * math.sin(angle))
end

function BN.LayoutButton()
  if BN.opt.button and not button then
    button = MooSkin.Night(CreateFrame("Button", "BullNecessitiesButton", Minimap))
    button:SetWidth(31)
    button:SetHeight(31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    -- a dark coin with a golden rim and his horns. Nobody's picture of the game, so it's as sharp as the rest.
    for _, one in ipairs({ { 27, "gold", 0.9, "BACKGROUND" }, { 24, "ground", 1, "BORDER" }, { 24, "veil", 0.12, "HIGHLIGHT" } }) do
      local disc = MooSkin.Fill(UI.Art(button, "Dot", 0, 0, one[1], one[1], one[4]), one[2], one[3])

      disc:ClearAllPoints()
      disc:SetPoint("CENTER")
    end

    local horns = MooSkin.Fill(UI.Flat(button, 15, 6, -6, 19, "ARTWORK"), "goldink")

    horns:ClearAllPoints()
    horns:SetPoint("CENTER", 0, -1)
    button:SetScript("OnClick", function(_, which)
      if which == "RightButton" then
        BN.TogglePointer()
      else
        BN.Toggle()
      end
    end)
    button:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local scale = Minimap:GetEffectiveScale()
        local mx, my = Minimap:GetCenter()
        local x, y = GetCursorPosition()

        BN.opt.angle = math.deg(math.atan2(y / scale - my, x / scale - mx)) % 360
        Rim()
      end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText(BN.TITLE, 1, 0.82, 0.4)
      GameTooltip:AddLine(BN.Tongue("Click: the window"), 1, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Right-click: " .. (BN.opt.strip and "hide" or "show") .. " the pointer"), 1, 1, 1)
      GameTooltip:AddLine(BN.Tongue("Drag: move this button"), 1, 1, 1)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  end

  if button then
    Rim()
    UI.Show(button, BN.opt.button)
  end
end

-- Commands

local HELP = {
  { "", "opens and closes the window" },
  { "find", "finds anything: modules, settings, mounts, Echoes, builds, and answers. /bull find how do I get orbs" },
  { "ai", "a text about your character to copy, for a question to an AI outside of the game" },
  { "route", "begins Moo's Routes here, or ends it" },
  { "local", "picks up every call board quest of the zone where you are" },
  { "quests", "MooQuest: what your list of objectives shows and how it looks. /bull quests off brings Ebonhold's own one back" },
  { "lock", "locks what you wear, or opens the lock again. Locked, nothing goes on or comes off without your yes" },
  { "money", "MooMoney: what you pick up while you farm goes where it brings the most" },
  { "level", "begins Moovelong, or ends it" },
  { "school", "the guide to Ebonhold, by topic. /bull school torment opens the one about Torment" },
  { "new", "asks you again how you want to begin, and which modules you want" },
  { "after", "what to do after level 80, a guide by Redox with your own numbers" },
  { "farmalt", "the build for a hero that farms: Lifeburn first, and no tomes needed" },
  { "next", "goes on to the next place" },
  { "stop", "stops everything that it does for you" },
  { "where", "says where you are and where Moophisto points" },
  { "farm", "shows where to get cloth, ore, herbs and tomes. /bull farm silk looks for silk" },
  { "path", "a profession from 1 to 450, one step at a time. /bull path cooking opens that one" },
  { "book", "Moo's Herdbook: looks up Echoes, affixes, items, bosses, zones and creatures. /bull book onyxia looks for her" },
  { "fish", "Moo's Fishing: one key throws out the line and reels in, and it counts what you catch" },
  { "portal", "leads you to the nearest open Demonic Portal, or stops that. /bull portal here stays in the zone that you're in, /bull portal icecrown only goes to that one" },
  { "atlas", "Moo's Map: the world with waystones, contracts, portals and a search. /bull atlas westfall opens that zone, and every other word is looked for" },
  { "map", "shows the map over the screen in dungeons and raids, or hides it. /bull map reset puts it back into the middle, /bull map look opens the small window with its sliders" },
  { "ranks", "opens MooRanks, for guild leaders and officers" },
  { "artisan", "shows how to become a Tormented Artisan" },
  { "cooldowns", "shows what can only be made once a day, for all of your characters, and what can be taken apart" },
  { "tools", "shows or hides the bar with all tools of the Toolbelt" },
  { "modules", "shows or hides the bar with all modules" },
  { "favorites", "shows or hides the bar with only your favorites" },
  { "purse", "shows or hides the bar with your ashes, shards, orbs and essence" },
  { "tradebar", "shows or hides the bar with your professions" },
  { "text", "how large the words in the windows are: /bull text 120 makes them a fifth larger, /bull text 100 is normal" },
  { "icons", "changes how the bars look: words, Moophisto's pictures, or simple icons" },
  { "light", "bright windows, or dark ones again" },
  { "echoes on", "takes the Echoes of your build for you, /bull echoes off leaves them to you" },
  { "own", "make your own build: you pick every Echo yourself, and each card tells you about itself. /bull own off ends it" },
  { "do", "what do you want to do: /bull do portals, and the modules for that are there. /bull do everything brings all of them back" },
  { "goals", "what do you want to do today? The three best ways to ashes, shards, gold and more, with your own numbers" },
  { "ready", "whether you're ready for the next Torment, and what you're still missing" },
  { "prestige", "shows how far you are, and what's worth doing before a prestige. /bull prestige table has all of them up to the 75th" },
  { "stable", "opens your mounts and companions" },
  { "moodex", "every mount that there is, with its picture and how to get it. /bull moodex raven looks for that word" },
  { "mount", "takes one of the mounts that you like, or gets you down again. For a macro, too" },
  { "pet", "calls one of the companions that you like" },
  { "timer", "shows or hides the timer for your ten dungeons an hour" },
  { "dalaran", "takes you to Dalaran with its waystone, like Ctrl-T" },
  { "casino", "opens the Cowsino: roulette, blackjack, craps, slots and poker for free cowpies" },
  { "anvil", "opens the affix forge: put affixes on your gear, or learn them" },
  { "friends", "opens your friends and your guild, with what each of them plays" },
  { "moomog", "opens your looks: try them on, put them on, save outfits" },
  { "boss", "Moo's Bossmods: what each boss does and when. /bull boss loken opens him, /bull boss move lets you drag the bars" },
  { "pull", "counts down to a pull, for everybody in your group who has this addon. /bull pull 15 begins at 15, /bull pull 0 calls it off" },
  { "afk", "switches the timer on or off that shows how long you've been away and when the game logs you out" },
  { "raids", "which raid bosses each of your characters has looted this week" },
  { "siege", "when the next battle for Wintergrasp begins, and who signs you up. /bull siege go lets Moophisto lead you there" },
  { "calc", "what any number of ranks in the skill tree costs, also in shards before a prestige. /bull calc 20 begins with 20 ranks" },
  { "ui", "MooUI: a look of its own for your screen. /bull ui move lets you move things, /bull ui market opens the marketplace for layouts" },
  { "bar", "one more bar in MooUI, for skills, items, macros and mounts. /bull bar 8 adds one with 8 slots" },
  { "medals", "the achievements that bring you more ashes. /bull medals list puts the closest ones on your screen" },
  { "mine", "opens the list of your Echoes, to lock, swap or look at them" },
  { "ash", "opens the map of the skill tree, to pick what you want next" },
  { "undo", "brings back the build that you've deleted last" },
  { "list", "shows or hides the small list with the Echoes of your build" },
  { "swap", "forgets Echoes that aren't in your build with orbs, and takes what it wants instead" },
  { "upgrade", "makes the Echoes of your build better with orbs: a cheap draw, or a sure upgrade" },
  { "lasso", "catches the one Echo that you're after, as soon as it comes up or with orbs. /bull lasso swift puts Swift Step on the rope" },
  { "torment", "switches your Torment. /bull torment 30 is Torment XXX, /bull torment normal is Normal" },
  { "ask", "asks your target what it plays: Echoes, talents, gear. /bull ask Moobert asks Moobert" },
  { "web", "shows all Echoes of this life, and your past lives" },
  { "chat", "opens Moo Chat. /bull chat Moobert writes to Moobert" },
  { "alts", "on or off: talks in Moo Chat go on with all characters, and players you write with see their names" },
  { "herd", "opens The Herd, the chat for help with this addon" },
  { "bell", "shows Moophisto's last messages again" },
  { "cost", "how much memory each module needs and how long it works, with the switches beside that" },
  { "characters", "which settings count for all of your characters, and what this one has for itself" },
  { "debug", "shows what addons say to each other in hidden channels" },
  { "show", "brings the pointer back, or hides it" },
  { "arrow", "takes a simple arrow instead of Moophisto, or brings him back" },
  { "reset", "puts the pointer back into the middle" },
  { "instances", "resets all instances, as soon as everybody is out of them" },
  { "picker", "the Echo picker in a small window" },
  { "maker", "the Macro Maker: puts macros together out of your skills, without typing" },
  { "macros", "your macros, to share one of them in the chat" },
  { "nodes", "herbs, ore, chests and fishing pools around you, and Moophisto leads you from one to the next" },
  { "track", "Find Herbs, Find Minerals and Find Fish take turns by themselves, or stop doing that" },
  { "rare", "looks out for rare creatures around you and tells you when one is close, or stops that. /bull rare list says who lives around here" },
  { "meter", "shows the bars of the damage meter, or hides them" },
  { "mill", "mills the herbs that you've ticked, five with each press of one key or macro" },
  { "prospect", "the same with ore: a box with a tick for each kind" },
  { "dust", "disenchant with one key: the list of what goes and what stays, and the key for it" },
  { "feed", "the combat feed: one line for each skill, dot and proc, with all that it has done in the last seconds" },
  { "dps", "a clean test of your own damage, for a minute" },
  { "reports", "what you've reported about the map over the screen, ready to copy" },
  { "target", "auto target: attacks take the nearest enemy by themselves. Each time it goes on to the next: nowhere, dungeons below 80, all dungeons and raids, everywhere" },
  { "scan", "with a name: a note comes up as soon as somebody with that name is close" },
  { "settings", "opens the settings" },
  { "thanks", "everybody who helped with ideas, bug reports and their own addons" },
  { "tour", "goes once through all modules, one short stop each" },
  { "walk", "opens the walkthroughs: Moophisto shows you a module step by step" },
  { "way", "with the name of a window, like /bull way Skill tree, Endless: Moophisto points at each click until you're there. /bull go opens it at once" },
  { "all", "switches between one window with all modules and a window for each" },
  { "help", "shows how everything works, and this list" },
}

-- only hunters have a use for it
if select(2, UnitClass("player")) == "HUNTER" then
  table.insert(HELP, { "zoo", "Moo's Zoo: every beast that you can tame, and the way to it. /bull zoo worm opens that family" })
end

BN.HELP = HELP

BN.TEXTSIZES = { 90, 130, 10 }          -- the smallest and the largest, and one step, in percent

-- how large the words are, without the windows around them
function BN.TextSize(percent)
  BN.opt.textsize = BN.Clamp(math.floor((tonumber(percent) or 100) + 0.5), BN.TEXTSIZES[1], BN.TEXTSIZES[2])
  BN.Refit()
  BN.ChatLetters()
  BN.Changed()
end

-- the light look or the dark one. on: true or false, without it the other one
function BN.Light(on)
  if on == nil then
    on = not BN.opt.light
  end

  BN.opt.light = on
  MooSkin.Set(on and "light" or "dark")
  BN.Changed()
end

local COMMANDS = {
  text = function(rest)
    local number = tonumber((gsub(rest or "", "%%", "")))

    if rest == "+" or rest == "-" then
      BN.TextSize(BN.opt.textsize + (rest == "+" and 1 or -1) * BN.TEXTSIZES[3])
    elseif number or rest and rest ~= "" then
      BN.TextSize(number)
    end

    BN.Say("the words in the windows are at %d%% now. /bull text 120 makes them larger, /bull text 100 is the normal size.", BN.opt.textsize)
  end,
  light = function() BN.Light() end,
  dark = function() BN.Light(false) end,
  [""] = BN.Toggle,
  find = function(rest) BN.Seek.Open(rest) end,
  search = function(rest) BN.Seek.Open(rest) end,
  ai = function(rest)
    BN.UI.CodeBox("For an AI outside of the game", "The game can't talk to an AI. Copy this with Ctrl-C and paste it into Claude, ChatGPT or any other one. Your question and your character are in it, but no names.", BN.Seek.Paper(rest))
  end,
  route = function()
    if BN.Routes.On() then
      BN.SetMode(nil)
    else
      BN.Routes.Begin()
    end
  end,
  level = function()
    if BN.Level.On() then
      BN.SetMode(nil)
    else
      BN.Level.Begin()
    end
  end,
  after = function() BN.OpenPage("level", "after") end,
  goals = function() BN.OpenPage("goals", "today") end,
  today = function() BN.OpenPage("goals", "today") end,
  ready = function() BN.OpenPage("goals", "ready") end,
  farmalt = function() BN.TomesFarm() end,
  school = function(rest) BN.OpenPage("school", rest and rest ~= "" and (BN.School.Find(rest)) or nil) end,
  new = function() BN.School.Enrol() end,
  next = function() BN.SkipNow() end,
  walk = function() BN.Tour:Menu(last) end,
  go = function(rest) BN.LinkTo.Open(rest) end,
  way = function(rest) BN.Guided.Show(rest) end,
  tour = function() BN.TakeTour() end,
  ash = function() BN.OpenPage("ash") end,
  mine = function() BN.OpenPage("echoes") end,
  moomog = function() BN.OpenPage("moomog") end,
  raids = function() BN.OpenPage("raids") end,
  boss = function(rest)
    if rest == "move" then
      BN.BossBars.Move(not BN.BossBars.Moving())
    else
      BN.Fights.Find(rest)
      BN.OpenPage("bossmods")
    end
  end,
  pull = function(rest) BN.Fights.Pull(rest) end,
  afk = function(rest) BN.Away.Command(rest) end,
  siege = function(rest)
    if rest == "go" then
      BN.Siege.Go()
    else
      BN.OpenPage("siege")
    end
  end,
  medals = function(rest)
    if rest == "list" then
      BN.Medals.Show(not BN.opt.medallist)
    else
      BN.OpenPage("medals")
    end
  end,
  friends = function() BN.OpenPage("friends") end,
  guild = function() BN.OpenPage("friends", "guild") end,
  undo = function()
    local build = BN.UndropBuild()

    BN.Say(build and "%s is back in your list." or "There's nothing to bring back.", build and build.name)
  end,
  anvil = function() BN.OpenPage("anvil", "gear") end,
  prestige = function(rest)
    BN.Prestige.Turn(rest == "table")
    BN.OpenPage("prestige")
  end,
  calc = function(rest) BN.ShowCalc(nil, tonumber(rest)) end,
  stable = function() BN.OpenPage("stable") end,
  mounts = function() BN.OpenPage("stable", "mounts") end,
  pets = function() BN.OpenPage("stable", "pets") end,
  mount = function() BN.Stable.Ride() end,
  pet = function() BN.Stable.Pet() end,
  timer = function() BN.Countdown.Switch() end,
  dalaran = function() BN.Dalaran.Go() end,
  lockout = function() BN.Countdown.Switch() end,
  casino = function(name) BN.OpenPage("casino", lower(name or "")) end,
  cowsino = function(name) BN.OpenPage("casino", lower(name or "")) end,
  list = function() BN.Little.Show(not BN.opt.tally) end,
  own = function(rest)
    if rest == "off" then
      BN.MyOwn.Stop()
    else
      BN.MyOwn.Open()
    end
  end,
  echoes = function(rest)
    BN.MyOwn.Take(rest ~= "off" and (rest == "on" or not BN.MyOwn.Takes()))
    BN.Say(BN.MyOwn.Takes() and "I take the Echoes of your build for you." or "You take your Echoes yourself. The pointer says which one is good.")
  end,
  all = function() BN.SetOverview(not BN.opt.overview) end,
  chat = function(name) BN.ToggleChat(name ~= "" and name or nil) end,
  macros = function() BN.Macros.Pick() end,
  maker = function() BN.OpenPage("maker") end,
  nodes = function() BN.OpenPage("nodes") end,
  herbs = function() BN.OpenPage("nodes") end,
  ore = function() BN.OpenPage("nodes") end,
  track = function()
    BN.Tracks.Chosen(-1)
    BN.Say(BN.opt.trackturns and "Whatever finds herbs, ore or fish takes turns by itself now." or "What the minimap looks for stays the way you set it.")
  end,
  macro = function() BN.Macros.Pick() end,
  debug = function() BN.ToggleDebug() end,
  alts = function(rest) BN.People.Command(rest) end,
  herdlog = function(rest) BN.HerdLog.Toggle(rest) end,
  -- who has asked about you, see Lookup.lua
  asked = function() BN.Lookup.ShowLog() end,
  -- for testers with a pass, and for Moophisto, who gives them. Both aren't on the list of commands.
  lookup = function(rest) BN.Lookup.Toggle(rest) end,
  pass = function(rest) BN.Lookup.Pass(rest) end,
  herd = function() BN.AskHerd() end,
  bell = function(word) BN.Bell.Open(lower(word or "")) end,
  -- Moophisto's own seal in the chats, see Badge.lua. It isn't on the list of commands, because nobody else has one.
  badge = function() BN.Badge.Switch() end,
  message = function(word) BN.Bell.Open(lower(word or "")) end,
  -- everything that this addon does by itself, not only what the pointer shows
  stop = function()
    local off, lasting = {}, false

    if BN.Mode() then
      off[#off + 1] = BN.Halt.Mode()
    end

    if BN.Swap.On() then
      off[#off + 1] = "swapping Echoes"
      BN.Swap.Stop(false)
    end

    if BN.Grades.On() then
      off[#off + 1] = "upgrading Echoes"
      BN.Grades.Stop()
    end

    if BN.opt.swap and BN.Build() then
      off[#off + 1], lasting = "swapping by itself at level 80", true
      BN.Swap.Switch(false)
    end

    if BN.MyOwn.Takes() and BN.Build() then
      off[#off + 1], lasting = "taking Echoes", true
      BN.opt.echoes = false
    end

    if BN.opt.talents and BN.Build() then
      off[#off + 1], lasting = "learning talents", true
      BN.opt.talents = false
    end

    if BN.opt.claim and #BN.Finished() > 0 then
      off[#off + 1], lasting = "turning in finished contracts", true
      BN.opt.claim = false
      BN.StopBoard()
    end

    if BN.Tree.Buys() then
      off[#off + 1], lasting = "buying the skill tree", true
      BN.Tree.Switch(false)
    end

    if BN.Mode() then
      BN.SetMode(nil)
    end

    -- what's unfinished in the dungeon that you've left stays in your quest log
    if BN.HasSoon("leave") then
      off[#off + 1] = "giving up contracts"
      BN.me.visited = {}
      BN.StopSoon("leave")
    end

    BN.StopSoon("echo")
    BN.StopSoon("swap")
    BN.StopSoon("talents")
    BN.StopSoon("tree")
    BN.Say(off[1] and "Stopped: %s." or "Nothing is on.", table.concat(off, ", "))

    if lasting then
      BN.Say("That stays off. The settings have the ticks for it.")
    end
  end,
  -- for checking the hand: everything that it's made of
  where = function()
    local x, y, _, map = BN.Here()
    local target = BN.Target()

    BN.Say(x and format("You: %s, %d %d on map %d.", BN.Where({ map = map, x = x, y = y }), x, y, map) or "I can't tell where you are.")
    BN.Say(target and format("Target: %s, %d %d on map %d, %s.", BN.Where(target), target.x, target.y, target.map, BN.Far(target) and BN.Plural(BN.Round(BN.Far(target)), "yard")
      or "another continent") or "No target.")
  end,
  show = function() BN.TogglePointer() end,
  arrow = function() BN.SwapGuide() end,
  reset = function() BN.ResetPointer() end,
  tomes = function() BN.OpenPage("tomes") end,
  upgrade = function() BN.ShowGrades() end,
  lasso = function(rest) BN.ShowLasso(BN.Lasso.Named(rest)) end,
  swap = function()
    BN.OpenPage("tomes", "swap")

    if not BN.Build() then
      BN.Say("Follow a build first.")
    end
  end,
  tree = function() BN.OpenPage("tree") end,
  run = function(word) BN.RunPanel.Command(lower(word or "")) end,
  torment = function(rest) BN.Torment.Command(rest) end,
  tool = function() BN.Tools.SetBar(not BN.Tools.BarIsOn()) end,
  module = function() BN.Modules.Set(not BN.opt.modules) end,
  favorite = function() BN.Stars.SetBar(not BN.opt.favbar) end,
  purse = function() BN.Purse.Set(not BN.opt.purse) end,
  tradebar = function() BN.Trades.Set(not BN.opt.tradebar) end,
  icon = function() BN.NextBarLook() end,
  ui = function(rest)
    if rest == "move" then
      BN.MooUI.Move(not BN.MooUI.moving)
    else
      BN.OpenPage("mooui", (rest == "market" or rest == "pieces") and rest or nil)
    end
  end,
  bar = function(rest) BN.MooUI.Own.Command(rest) end,
  web = function() BN.OpenPage("web", "web") end,
  live = function() BN.OpenPage("web", "web") end,
  farm = function(rest) BN.OpenPage("farm", rest ~= "" and rest or nil) end,
  path = function(rest) BN.Path.Command(rest) end,
  zoo = function(rest)
    if BN.Zoo then
      BN.Zoo.Command(rest)
    else
      BN.Say("Moo's Zoo is only there for hunters.")
    end
  end,
  moodex = function(rest) BN.Moodex.Command(rest) end,
  book = function(rest) BN.OpenPage("herdbook", rest ~= "" and rest or nil) end,
  cost = function() BN.OpenPage("gauge") end,
  characters = function() BN.ShowSame() end,
  memory = function() BN.OpenPage("gauge") end,
  fish = function() BN.OpenPage("fishing") end,
  portal = function(rest)
    local pick = BN.Portals.Named(rest)

    if pick then
      BN.Portals.Choose(pick)

      if not BN.Portals.On() then
        BN.Portals.Begin()
      end
    elseif rest and rest ~= "" then
      BN.Say(BN.Speak("There are no portals in \"%s\" on this continent. Try /bull portal here, or the name of a zone.", rest))
    elseif BN.Portals.On() then
      BN.SetMode(nil)
    else
      BN.Portals.Begin()
    end
  end,
  rift = function() BN.OpenPage("portal") end,
  ask = function(rest) BN.Live.Open(rest) end,
  look = function(rest) BN.Live.Open(rest) end,
  board = function() BN.Tools.OpenView("board") end,
  ["local"] = function() BN.Local.Pick() end,
  pickup = function() BN.Local.Pick() end,
  belt = function() BN.OpenPage("belt") end,
  toolbelt = function() BN.OpenPage("belt") end,
  vendor = function() BN.OpenPage("belt", "vendor") end,
  merchant = function() BN.OpenPage("vendor") end,
  loot = function() BN.OpenPage("belt", "loot") end,
  salvage = function() BN.OpenPage("belt", "salvage") end,
  panel = function() BN.OpenPage("panel") end,
  crafts = function() BN.OpenPage("crafts") end,
  professions = function() BN.OpenPage("crafts") end,
  money = function() BN.OpenPage("money") end,
  lock = function() BN.GearLock.Set(not BN.GearLock.On()) end,
  quest = function(word) BN.QuestBar.Command(lower(word or "")) end,
  quests = function(word) BN.QuestBar.Command(lower(word or "")) end,
  objectives = function(word) BN.QuestBar.Command(lower(word or "")) end,
  moomoney = function() BN.OpenPage("money") end,
  artisan = function() BN.OpenArtisan() end,
  rank = function() BN.OpenPage("ranks") end,
  cooldown = function()
    if not BN.OpenPanel("cooldowns") then
      BN.OpenPage("crafts")
    end
  end,
  atlas = function(rest) BN.OpenPage("atlas", rest and rest ~= "" and rest or nil) end,
  map = function(word)
    if lower(word or "") == "reset" then
      BN.Over.Reset()
    elseif lower(word or "") == "look" then
      BN.Over.ToggleSet()
    else
      BN.Over.Switch(not BN.opt.over)
    end
  end,
  overlay = function() BN.Over.Switch(not BN.opt.over) end,
  instances = function() BN.ResetAll() end,
  scan = function(name) BN.Spotter.Command(name) end,
  rare = function(word) BN.Rares.Command(word) end,
  reports = function() BN.MapBug.Show() end,
  target = function(word)
    local at = 1

    for index, one in ipairs(BN.Aim.WHERE) do
      if one[1] == BN.Aim.Where() then
        at = index
      end
    end

    word = lower(word or "")
    -- a word for one of them, or the next one
    BN.Aim.SetWhere(({ off = "off", leveling = "level", level = "level", dungeons = "dungeons", raids = "dungeons", everywhere = "all", all = "all", on = "all" })[word] or BN.Aim.WHERE[at % #BN.Aim.WHERE + 1][1])

    for _, one in ipairs(BN.Aim.WHERE) do
      if one[1] == BN.Aim.Where() then
        BN.Say("Auto target: %s.", BN.Tongue(one[2]))
      end
    end
  end,
  picker = function() BN.Picker.Open() end,
  -- what you want to do, and the modules for it, see Activity.lua
  ["do"] = function(rest) BN.Activity.Command(rest) end,
  meter = function(word)
    if word and word ~= "" then
      BN.OpenPage("meter")
    else
      BN.MeterBars.Set(BN.MeterBars.Wanted() and "off" or "on")
    end
  end,
  dps = function(seconds) BN.MeterBars.Test(tonumber(seconds)) end,
  -- the combat feed: on and off, or "move"
  mill = function() BN.Grind.Toggle("mill") end,
  prospect = function() BN.Grind.Toggle("prospect") end,
  dust = function(word)
    if word == "macro" then
      BN.Dusting.PutMacro()
    else
      BN.Dusting.Toggle()
    end
  end,
  feed = function(word)
    if word == "move" then
      BN.Feed.Move(not BN.Feed.moving)
    else
      BN.Feed.Switch(not BN.opt.feed)
      BN.Say(BN.opt.feed and "The combat feed is on: one line for each skill, with all that it has done in the last seconds. /bull feed move lets you drag it." or "The combat feed is off.")
    end
  end,
  options = function() BN.OpenPage("settings") end,
  setting = function() BN.OpenPage("settings") end,
  thanks = function() BN.OpenPage("settings", "thanks") end,
  thank = function() BN.OpenPage("settings", "thanks") end,
}

-- the module that a command belongs to, when that one isn't the word itself. If it's off it asks first whether it should come back.
local MODULE = { route = "routes", level = "level", echoes = "tomes", list = "tomes", swap = "tomes", undo = "tomes", chat = "chat", tool = "belt", board = "belt", artisan = "crafts",
  cooldown = "crafts", moomoney = "money", quest = "mooquest", quests = "mooquest", objectives = "mooquest" }

local function List()
  for _, line in ipairs(HELP) do
    BN.Say("|cffffd166/bull %s|r %s", line[1], line[2])
  end
end

COMMANDS.help = function()
  List()
  BN.ShowGuide()
end

-- what a word does, and which module that belongs to, or nil
local function Known(word)
  word = lower(word or "")
  word = COMMANDS[word] and word or gsub(word, "s$", "")

  return word ~= "" and COMMANDS[word] or nil, MODULE[word]
end

local function Command(text)
  local word, rest = match(text or "", "^%s*(%S*)%s*(.-)%s*$")
  local run, module = Known(word)

  run = run or word == "" and COMMANDS[""]

  local function Run()
    run(rest or "")
    BN.Changed()
  end

  if not BN.ready or lower(word or "") == "quick" and BN.Quick.Command(lower(rest or "")) then
    return
  elseif run then
    if not module or not BN.Switch.Blocks(module, Run) then
      Run()
    end
  else
    List()
  end
end

BN.Start(function()
  BN.LayoutButton()
  BN.View(Draw)
  SLASH_BULLNECESSITIES1 = "/bull"
  SLASH_BULLNECESSITIES2 = "/bullnecessities"
  SlashCmdList.BULLNECESSITIES = function(text) BN.Safe(Command, text) end
  SLASH_BULLNECESSITIESPLAY1 = "/cowsino"
  SlashCmdList.BULLNECESSITIESPLAY = function(text) BN.Safe(COMMANDS.casino, match(text or "", "^%s*(%S*)")) end
  -- /moo is one of the game's own emotes, so it still moos. Only with a word that belongs here, like /moo debug, it's a command.
  SLASH_BULLNECESSITIESMOO1 = "/moo"
  SlashCmdList.BULLNECESSITIESMOO = function(text)
    if Known(match(text or "", "^%s*(%S*)")) then
      BN.Safe(Command, text)
    else
      DoEmote("MOO", text)
    end
  end
end)

-- for the key bindings
BINDING_HEADER_BULLNECESSITIES = "Bull Necessities by Moophisto"

local KEYS = { WINDOW = "Open and close the window", POINTER = "Show and hide the pointer", NEXT = "Next place", NO = "Say no to what's about to happen", YES = "Say yes to it",
  CHAT = "Moo Chat: answer the last whisper", MAP = "Map over the screen", ATLAS = "Moo's Map", DALARAN = "Teleport to Dalaran", LOCAL = "Pick up local quests", DO = "What do you want to do?" }

function BN.NameKeys()
  for key, text in pairs(KEYS) do
    _G["BINDING_NAME_BULLNECESSITIES_" .. key] = BN.Tongue(text)
  end

  _G["BINDING_NAME_CLICK BullNecessitiesTarget:LeftButton"] = BN.Tongue("Target the boss that's close, or the nearest enemy")
  _G["BINDING_NAME_CLICK BullNecessitiesDust:LeftButton"] = BN.Tongue("Disenchant the next thing")
  _G["BINDING_NAME_CLICK BullNecessitiesMill:LeftButton"] = BN.Tongue("Mill the next five herbs")
  _G["BINDING_NAME_CLICK BullNecessitiesProspect:LeftButton"] = BN.Tongue("Prospect the next five pieces of ore")
  _G["BINDING_NAME_CLICK BullNecessitiesFish:LeftButton"] = BN.Tongue("Fishing: throw out the line, and reel in")
end

BN.NameKeys()

function BullNecessities_Key(what)
  if BN.ready then
    BN.Safe(function()
      if what == "window" then
        BN.Toggle()
      elseif what == "pointer" then
        BN.TogglePointer()
      elseif what == "next" then
        BN.SkipNow()
      elseif what == "yes" then
        BN.SayYes(true)
      elseif what == "map" then
        BN.Over.Switch(not BN.opt.over)
      elseif what == "atlas" then
        BN.Atlas.Toggle()
      elseif what == "dalaran" then
        BN.Dalaran.Go()
      elseif what == "local" then
        BN.Local.Pick()
      elseif what == "do" then
        BN.OpenPage("goals", "do")
      elseif what == "chat" then
        if not BN.Switch.Blocks("chat") then
          BN.AnswerChat(BN.KeyLetters("BULLNECESSITIES_CHAT"))
        end
      else
        BN.SayNo()
      end

      BN.Changed()
    end)
  end
end

