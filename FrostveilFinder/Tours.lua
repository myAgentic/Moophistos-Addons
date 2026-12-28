-- What the walkthroughs of Frostveil Finder show, step by step in the real window. The engine for it is Walk.lua, and the button for it is at the top of the window.

local ADDON, FF = ...

local TOURS = {
  { name = "gifts", title = "Gifts and Presents", page = "gifts", steps = {
    { at = { "zone" }, title = "Your zone", text = "How many Gifts and Presents are known here that your account hasn't opened yet. Each one opens once for all of your characters together." },
    { at = { "near" }, title = "The nearest ones", text = "A click lets the arrow point at it. Ctrl and a click teleports you to the nearest waystone. Hold the mouse on one to see who stands next to it, and whether it's above or "
      .. "below you." },
    { at = { "arrow" }, title = "Start the arrow", text = "That's all you need: it leads you to the nearest one, and on to the next as soon as you've opened it." },
    { at = { "travel" }, title = "Skip it, or get there faster", text = "A skipped one comes again tomorrow. Where nothing opens for you, your account has most likely opened it before, and it stays off your list. The other button teleports you to the waystone that's closest to the arrow's target." },
    { at = { "add" }, title = "You've found a new one?", text = "It's shared by itself when you open it. When you can't open it, stand in front of it and click here twice: then it's on everybody's list." },
    { at = { "flag" }, title = "Nothing is there?", text = "Report it while you stand there. When a second player says so, too, it goes off everybody's list. The other button tells you when the NPC next to a Gift comes into sight." },
    { at = { "ticks" }, title = "Possible and predicted ones", text = "Possible: one player has opened it so far. Predicted: nobody has yet, but the AI Predictive Algorithm expects one there, and about 8 out of 10 are right." },
    { at = { "finds" }, title = "Latest finds", text = "What other players open shows up here live, with who found it." },
    { at = { "codes" }, title = "Codes and settings", text = "A code carries your finds to somebody without this addon's channel, for example on Discord. The settings have the sound, the pop-ups and the icons on the map." },
  } },
  { name = "mine", title = "My finds, all characters", page = "mine", steps = {
    { at = { "bars" }, title = "Your whole account", text = "How many of all Gifts and Presents are open, and how many are missing for the title." },
    { at = { "people" }, title = "Who found what", text = "Your characters, with what each of them has opened. What one has opened stays closed for all others." },
    { at = { "zones" }, title = "Where some are left", text = "The zones with the most of them. A click points the arrow there." },
    { at = { "low" }, title = "Save now", text = "The game only writes your finds down when you log out or reload. This does it right away, so that a crash doesn't cost you anything." },
  } },
  { name = "event", title = "World bosses and the merchant", page = "event", steps = {
    { at = { "merchant" }, title = "The merchant", text = "What you've earned, and who takes it. A click pins her on the map, and the arrow leads you there." },
    { at = { "bosses" }, title = "The event's world bosses", text = "Alive, dead, or when they're expected back. The times are predictions that get better with every kill, and players with this addon tell each other what they see." },
    { at = { "bosses" }, title = "Go there", text = "Click: pin and arrow. Shift and a click: it also looks out for him. Ctrl and a click: a teleport close to him. A right-click marks him as looted for today." },
  } },
  { name = "groups", title = "Groups for world bosses", page = "groups", steps = {
    { at = { "level" }, title = "Your Torment", text = "Only players on the same level can be in one group. The list has all of them, and the button next to it switches as soon as you're in an inn or a big city." },
    { at = { "rows" }, title = "Groups that look for players", text = "\"Join\" asks the leader. When your level is another one it says so, and helps you to switch first." },
    { at = { "role" }, title = "What you play", text = "The leader sees that when you ask. Click it to change it." },
    { at = { "own" }, title = "Or start your own", text = "The boss, how many players, and whether you want to be asked about each one. Then put it on the list, and the addon sends the invites by itself." },
  } },
}

local walk

local function Ask()
  local panel = FF.PanelFrame()
  local ui = FF.ui
  local wide = ui.INNER + 8

  walk = walk or FF.NewWalk({ name = ADDON, art = "Interface\\AddOns\\FrostveilFinder\\", hand = "Point", top = 54, tours = TOURS, window = function() return panel end, shows = function(page)
    return panel:IsVisible() and not panel.folded and panel[page]:IsVisible() and true or false
  end, go = function(page) FF.OpenPage(page) end, title = function(page)
    return page == "gifts" and "the Gifts and Presents" or page == "mine" and "your finds" or page == "event" and "the world bosses" or "the boss groups"
  end, parts = function(page)
    local frame = panel[page]
    local parts = { page = { frame, ui.PAD - 4, -56, wide, panel:GetHeight() - 110 }, line = panel.tabs[page] }

    if page == "gifts" then
      parts.zone, parts.near, parts.finds, parts.arrow = { frame, ui.PAD - 4, -60, wide, 50 }, panel.near, panel.finds, panel.arrow
      parts.travel, parts.add, parts.flag = { panel.skip, panel.travel }, { panel.add.g, panel.add.p }, { panel.flag, panel.npc }
      parts.ticks, parts.codes = { panel.possible, panel.likely }, panel.codes
    else
      for name, piece in pairs(frame.pieces or {}) do
        parts[name] = piece
      end
    end

    return parts
  end, seen = function()
    FF.db.walked = type(FF.db.walked) == "table" and FF.db.walked or {}

    return FF.db.walked
  end, busy = function() return UnitAffectingCombat("player") end })

  return walk
end

-- the list with all of them, or the question for a page that somebody sees for the first time
function FF.Walkthrough()
  local panel = FF.PanelFrame()

  if not panel:IsShown() then
    panel:Show()
  end

  for page in pairs(panel.tabs) do
    if panel[page]:IsShown() then
      Ask():Menu(page)
    end
  end
end

function FF.OfferWalk(page)
  local panel = FF.PanelFrame()

  if panel:IsShown() and not panel.folded and panel[page]:IsShown() then
    Ask():Offer(page, panel.walk)
  end
end

-- for the tests
function FF.WalkEngine()
  return Ask()
end
