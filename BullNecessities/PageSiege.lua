-- The page Wintergrasp: how long until the next battle, whether one can sign up, how it is with the queue, and who signs you up where. It has no tab of its own: the bar with your ashes, Raid
-- Lockouts, the search and /bull siege lead to it. What it knows is in Siege.lua.

local _, BN = ...
local CreateFrame = MooSize.Frame

local UI, Siege = BN.UI, BN.Siege
local max, min = math.max, math.min

local WIDE, HIGH = 622, 274
local LEFT = 268                        -- how wide the box with the time is
local ROW = 27
local SPAN = 9000                       -- two and a half hours: how long the bar is that runs to the next battle

local part = {}

local function Build(frame)
  local box = UI.Box(frame, 0, 0, LEFT, 186, 0.85, 0.7)

  part.box = box
  box.under = UI.Line(box, "GameFontHighlightSmall", 14, -12, LEFT - 28)
  box.under:SetTextColor(0.62, 0.57, 0.64)
  box.clock = UI.Line(box, "GameFontNormalLarge", 14, -28, LEFT - 28)
  box.clock:SetTextColor(1, 0.83, 0.45)

  local file, _, flags = box.clock:GetFont()

  if file then
    box.clock:SetFont(file, 26, flags)
  end

  -- a game that doesn't take that has the size it came with
  if not box.clock:GetFont() then
    box.clock:SetFontObject(MooSize.Font("GameFontNormalLarge"))
  end

  box.bar = UI.Bar(box, 14, -73, LEFT - 28, 12, 0.93, 0.62, 0.24)
  box.words = UI.Label(box, "GameFontHighlightSmall", 14, -94, LEFT - 28)
  part.go = UI.Button(box, "Lead me to the sign-up", 14, -146, LEFT - 28, function() Siege.Go() end, "main", 28)
  UI.Tip(part.go, "Lead me to the sign-up", function()
    local one = Siege.Nearest()

    return BN.Speak("To %s in %s. The Dalaran waystone brings you close.", one[1], one[6])
  end)

  part.why = UI.Label(frame, "GameFontHighlightSmall", 2, -197, LEFT - 4)
  part.why:SetTextColor(0.8, 0.76, 0.84)
  part.why:SetText("Dying in there costs nothing. When you win it and the Reaper falls at its end, your contract bonus stays with you for two hours, even when you die.")

  local x = LEFT + 12

  UI.Line(frame, "GameFontNormal", x + 2, -4, WIDE - x):SetText("Who signs you up")
  part.list = UI.List(frame, x, -22, WIDE - x, 6, ROW, function(row)
    row.city = UI.Line(row, "GameFontHighlight", 8, -7, 110)
    row.name = UI.Line(row, "GameFontHighlightSmall", 124, -8, 130)
    row.name:SetTextColor(0.72, 0.67, 0.74)
    row.go = UI.Button(row, "Lead me", WIDE - x - 76, -3, 68, function() Siege.Go(row.item) end, "quiet", 21)
  end, function(row, one)
    row.city:SetText(one[6])
    BN.Verbatim(row.name, one[1])
  end)
  part.list.still = true

  part.call = UI.Tick(frame, "Ask me 15 minutes before a battle", x, -192, WIDE - x, function(on) BN.opt.siegecall = on end)
  UI.Tip(part.call, "Ask me 15 minutes before a battle", "A small question, once before each battle. Not in dungeons, not in a fight, and only from level 75 on.")
  part.map = UI.Tick(frame, "Show them on the world map", x, -214, WIDE - x, function(on)
    BN.opt.siegemap = on
    Siege.Pins()
  end)
  UI.Tip(part.map, "Show them on the world map", "On the maps of Dalaran and the large cities. A click on the sign sends Moophisto there.")
  part.purse = UI.Tick(frame, "The time on the bar with my ashes", x, -236, WIDE - x, function(on)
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
  BN.Verbatim(box.clock, state.on and BN.Clock(state.since) or state.wait and BN.Clock(state.wait) or "?")
  UI.Show(box.bar, state.on or state.wait)
  box.bar:Set(state.on and min(1, state.since / Siege.LONG) or state.wait and max(0, 1 - state.wait / SPAN) or 0, "")
  box.words:SetText(low and BN.Speak("Nobody is let in below level %d.", Siege.LEVEL) or Siege.Words())

  local good = not low and (state.open or state.queue)

  box.words:SetTextColor(good and 0.56 or 0.88, good and 0.88 or 0.86, good and 0.63 or 0.92)
  part.go:Look(good and not state.queue and "main" or "plain")
  part.list:Set(Siege.People(), "")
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
