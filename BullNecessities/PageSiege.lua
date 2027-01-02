-- The page Wintergrasp: how long until the next battle, whether one can sign up, how it is with the queue, and who signs you up where. It has no tab of its own: the bar with your ashes, Raid
-- Lockouts, the search and /bull siege lead to it. What it knows is in Siege.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Siege, Skin = BN.UI, BN.Siege, MooSkin
local max, min = math.max, math.min

local WIDE, HIGH = 622, 274
local CARD = 194                         -- how high the box with the time is
local LEFT = 268                        -- how wide the box with the time is
local ROW = 27
local SPAN = 9000                       -- two and a half hours: how long the bar is that runs to the next battle

local part = {}

local function Build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, CARD)

  part.box = box
  box.under = Skin.Ink(UI.Line(box, "GameFontHighlightSmall", 16, -14, LEFT - 32), "soft")
  box.clock = Skin.Ink(UI.Line(box, "GameFontNormalLarge", 16, -30, LEFT - 32), "ink")

  local file, _, flags = box.clock:GetFont()

  if file then
    box.clock:SetFont(file, 26, flags)
  end

  -- a game that doesn't take that has the size it came with
  if not box.clock:GetFont() then
    box.clock:SetFontObject(MooSize.Font("GameFontNormalLarge"))
  end

  box.bar = UI.Thin(box, 16, -72, LEFT - 32)
  box.words = UI.Label(box, "GameFontHighlightSmall", 16, -88, LEFT - 32)
  box.near = Skin.Ink(UI.Line(box, "GameFontHighlightSmall", 16, -CARD + 62, LEFT - 32), "soft")
  part.go = UI.Button(box, "", 16, -CARD + 42, LEFT - 32, function()
    if Siege.Leads() then
      BN.SetMode(nil)
    else
      Siege.Go()
    end
  end, "main", 28)
  UI.Tip(part.go, function() return Siege.Leads() and "Stop" or "Lead me there" end, function()
    local one = Siege.Nearest()

    return BN.Speak("To %s in %s. The Dalaran waystone brings you close.", one[1], one[6])
  end)

  part.why = UI.Label(frame, "GameFontHighlightSmall", 2, -CARD - 12, LEFT - 4)
  Skin.Ink(part.why, "soft")
  part.why:SetText("Dying in there costs nothing. When you win it and the Reaper falls at its end, your contract bonus stays with you for two hours, even when you die.")

  local x = LEFT + 12

  UI.Line(frame, "GameFontNormal", x + 8, -2, WIDE - x - 8):SetText("Who signs you up")
  part.list = UI.List(frame, x, -22, WIDE - x, 6, ROW, function(row)
    row.city = UI.Line(row, "GameFontHighlight", 8, -7, 110)
    row.name = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", 124, -8, 130), "soft")
    row.near = Skin.Ink(UI.Line(row, "GameFontHighlightSmall", WIDE - x - 84, -8, 76, "RIGHT"), "soft")
    row.near:SetText("nearest")
  end, function(row, item)
    row.city:SetText(item.one[6])
    BN.Verbatim(row.name, item.one[1])
    UI.Show(row.near, item.first)
  end, function(item) Siege.Go(item.one) end)
  part.list.still = true

  part.call = UI.Tick(frame, "Ask me 15 minutes before a battle", x + 8, -191, WIDE - x - 8, function(on) BN.opt.siegecall = on end)
  UI.Tip(part.call, "Ask me 15 minutes before a battle", "A small question, once before each battle. Not in dungeons, not in a fight, and only from level 75 on.")
  part.map = UI.Tick(frame, "Show these mages on the world map", x + 8, -213, WIDE - x - 8, function(on)
    BN.opt.siegemap = on
    Siege.Pins()
  end)
  UI.Tip(part.map, "Show these mages on the world map", "On the maps of Dalaran and the large cities. A click on the sign sends Moophisto there.")
  part.purse = UI.Tick(frame, "The time on the bar with my ashes", x + 8, -235, WIDE - x - 8, function(on)
    BN.opt.pursesiege = on
    BN.opt.purse = on or BN.opt.purse
    BN.Changed()
  end)
  UI.Tip(part.purse, "The time on the bar with my ashes", "Next to your ashes and shards: how long until the next battle. A click on it opens this page.")
end

local function Refresh()
  local state, box = Siege.State(), part.box
  local low = UnitLevel("player") < Siege.LEVEL

  box.under:SetText(state.on and "The battle is on, for" or state.wait and "Next battle in" or "Next battle")
  if state.on or state.wait then
    BN.Verbatim(box.clock, BN.Clock(state.on and state.since or state.wait))
  else
    box.clock:SetText("Not known yet")
  end

  UI.Show(box.bar, state.on or state.wait)
  box.bar:Set(state.on and min(1, state.since / Siege.LONG) or state.wait and max(0, 1 - state.wait / SPAN) or 0)
  box.words:SetText(low and BN.Speak("Nobody is let in below level %d.", Siege.LEVEL) or Siege.Words())

  -- without a time there's no bar, and the words move up
  box.words:SetPoint("TOPLEFT", 16, (state.on or state.wait) and -88 or -70)

  local good = not low and (state.open or state.queue)

  Skin.Ink(box.words, good and "good" or "ink")
  box.near:SetText(BN.Speak("Nearest: %s", Siege.Nearest()[6]))
  UI.Go(part.go, Siege.Leads(), good and not state.queue)

  local list = {}

  for index, one in ipairs(Siege.Near()) do
    list[index] = { one = one, first = index == 1, tipTitle = one[1], tip = "Click: Moophisto leads you to this one." }
  end

  part.list:Set(list, "")
  part.call:Set(BN.opt.siegecall)
  part.map:Set(BN.opt.siegemap)
  part.purse:Set(BN.opt.pursesiege and BN.opt.purse)
  BN.HeadLine("")
end

BN.Page({ name = "siege", label = "Wintergrasp", moo = 19, big = { WIDE + 28, HIGH + 40 }, build = Build, refresh = Refresh,
  tip = "When the next battle for Wintergrasp begins, whether you can sign up, and who does that where.", parts = function()
    return { clock = part.box, go = part.go, people = part.list, ticks = { part.call, part.map, part.purse } }
  end })

BN.Start(function()
  BN.Every(1, function()
    if BN.PageOpen("siege") then
      Refresh()
    end
  end)
end)
