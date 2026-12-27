-- The settings, behind the wheel at the top.

local _, BN = ...

local UI = BN.UI
local format = string.format

local page = { name = "settings", hat = "HatGear" }
local ticks, steps = {}, {}

-- What stands in a column: a heading is a text alone. A tick is { option, words, tip, what else happens, where it's from when it isn't an option }. A number belongs to the ticks
-- above it: { option, words, tip, low =, high =, step =, look = how it's written }. And { "home" } is the place for the teleport.
local SELF = { {
  "Everything",
  { "ask", "Wait for my click before each step", "Nothing runs down any more. Each step asks, and waits for your Yes. There's a key for Yes and one for No in the game's key bindings." },
  "Moo's Routes",
  { "board", "Turn in and take the call board's contracts for me", "While a route is on, and only at a call board or with the Toolbelt's." },
  { "claim", "Turn in every finished one, whatever is on", "As soon as a call board is close, or anywhere with the Toolbelt's. It says so three seconds before, with a No." },
  { "again", "Take them again until their tally is full", "2 of 7 means that it can be done five more times." },
  { "outgrown", "Not those that pay less than", "The call board's contracts for lower levels than yours pay only a part of their ashes. This leaves out those that pay less than so much.", low = 0, high = 100, step = 10, look = "%d%%" },
  { "raids", "Take daily and weekly raid contracts", "At level 80, as soon as a call board is close, or anywhere with the Toolbelt's. A bar says which one a few seconds before, and a No counts for good." },
  { "once", "Ask me about Torment contracts", "Each of them works once for your whole account, whichever character does it. So they're never taken by themselves. It asks when you're where they can be done." },
  "By the Tomes",
  { "echoes", "Take Echoes for me", "Only with a build that you follow. It says what it takes a few seconds before, with a No, and Ebonhold's window for it stays away. Without this the pointer only says which one to pick." },
  { "think", "Seconds to say no", low = 3, high = 10, step = 1, look = "%d s" },
  { "banish", "Banish Echoes on the never list" },
  { "keep", "Rerolls that stay for later", low = 0, high = 30, step = 1, look = "%d" },
  { "swap", "Swap Echoes with orbs at level 80", "Forgets what isn't in your build with Orbs of Lost Memories, one after the other, and takes what it wants out of the new choices. Not in a fight or a dungeon, and with a No. By the Tomes has more under Swap: what you want to keep, and how many orbs stay.", function(on) BN.Swap.Switch(on) end },
  { "talents", "Learn talents for me", "Only with a build that you follow. It says where the points go a few seconds before, with a No. Without this the pointer has a button for it." },
  { "tips", "Show in tooltips what your build wants of an item" },
  { "setup", "Share what I play, and see what others play", "Players with this addon pass on what they play at level 80: Echoes, talents, affixes, gear, enchants, gems, stats, prestige and skill tree. They pass on the talents that they've heard of others, too. That's what the builds here learn from. Without the tick nothing goes out, and nothing comes in." },
}, {
  "Moovelong",
  { "travel", "Teleport to the Spirit Healer when a contract is done", "Out of the finder's dungeon, too. You have some seconds for the loot and for a No, and it waits while you walk, loot or fight." },
  { "home" },
  { "take", "Take the best contract at the Spirit Healer", "One at a time, the one that you've chosen on the page or the one with the highest bonus. Three seconds after the healer's window opens, with a No." },
  { "find", "Join the dungeon finder for a dungeon contract", "It joins, leaves the wrong ones and joins again until it's yours, each time with a No. Your only click is the game's own button Enter Dungeon." },
  { "wait", "Seconds to say no", low = 3, high = 10, step = 1, look = "%d s" },
  { "boardtoo", "Take the call board's contracts for a dungeon", "Daily and weekly ones for the dungeon of your contract, and those about the dungeon finder." },
  { "giveup", "Give them up when I leave it", "What the call board wants from a dungeon and isn't done when you leave it goes back to the board, eight seconds later, with a No. What takes several visits stays." },
  { "quests", "Take and turn in the guide's quests", "Only the guide's own quests, and only while Moovelong is on." },
  { "ward", "Show a button for Last Resort while it isn't on me", "Next to the pointer, and only if you have that skill and a bonus or a contract to lose. When something would kill you, it takes you out instead, so the bonus stays." },
  { "outdoors", "At level 80: creatures out in the world first", "That's quicker than dungeons, and nothing there is heroic. Without the tick it's always the highest bonus, like on the way up." },
  "Skill tree",
  { "tree", "Buy the next steps for me", "It says what it buys five seconds before, with a No. What's bought can never be taken back.", function(on) BN.Tree.Switch(on) end, function() return BN.Tree.Buys() end },
} }
local LOOK = { {
  "The pointer",
  { "strip", "Show it", "A click on it opens the window, and you can drag it anywhere. A right-click on its little minus hides it, everything goes on." },
  { "idle", "Show it when nothing is on, too" },
  { "lock", "Lock it: it stays where it is, and clicks go through", "Its buttons still work.", function() BN.LayoutPointer() end },
  { "small", "Small: Moophisto, task and one button", nil, function() BN.LayoutPointer() end },
  { "cheer", "Thumbs up when something is done", "When a quest is complete, when a stretch of the way is done, when the bonus of your contracts grows, or with a new level. With an arrow it's a green tick." },
  { "sound", "A sound when he goes on to the next place" },
  { "scale", "Size", low = 60, high = 160, step = 10, look = "%d%%" },
}, {
  "Map over the screen (beta)",
  { "over", "Show it", "A see-through map, with you in the middle of it. The minimap is gone meanwhile. /bull map does the same.", function(on) BN.Over.Switch(on) end },
  { "overworld", "Out in the world, too", "Without the tick it only comes in dungeons and raids.", function() BN.Over.Look() end },
  { "overmini", "Hide the minimap meanwhile", nil, function() BN.Over.Look() end },
  { "overroute", "Show the way to the nearest boss", "The route with the moving arrows. It learns from every run, because Ebonhold has changed some dungeons.", function() BN.Over.Look() end },
  { "overlock", "Lock it: it stays where it is, as it is", "Without the tick there's a small bar at its top while your mouse is at its edge. Drag it to move the map, turn the wheel on it to get closer, or with Shift to make it more or less see-through. Pull at the lower right corner for another size. /bull map reset puts everything back." },
  { "overalpha", "How solid it is", low = 5, high = 100, step = 5, look = "%d%%" },
  { "oversize", "How big it is", low = 40, high = 250, step = 10, look = "%d%%" },
  { "overzoom", "How close it is", low = 30, high = 400, step = 10, look = "%d%%" },
  "World map",
  { "arrow", "A flat arrow for yourself on the world map", "The game's own one is a small model that gets out of shape while the mouse moves. This one stays an arrow." },
  "Around it",
  { "belt", "Page Toolbelt instead of Ebonhold's windows", "The Toolbelt's button at the bottom of the screen opens this addon's page for the vendor's rules and for Scavenger's Eye." },
  { "button", "Button at the minimap", "A click opens the window, a right-click hides the pointer or brings it back.", function() BN.LayoutButton() end },
  { "modules", "Bar with all modules", "A tab for every module, right on the screen. It folds up and can be dragged anywhere. /bull modules does the same." },
} }

local parts = {}

-- where the teleport for a contract goes: Kharanos and the others, and at the end the nearest one
local function HomeWord()
  for _, home in ipairs(BN.HOMES) do
    if home[1] == BN.opt.home then
      return home[2]
    end
  end

  return "the nearest"
end

local function NextHome()
  local list = {}

  for index, home in ipairs(BN.HOMES) do
    list[index] = home[1]
  end

  list[#list + 1] = 0

  for index, id in ipairs(list) do
    if id == BN.opt.home then
      BN.opt.home = list[index % #list + 1]
      break
    end
  end

  BN.Changed()
end

local IN = 21                           -- so far in are the words behind a tick, and everything that belongs to it

local function Number(frame, one, x, y, width)
  UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 96):SetText(one[2])

  local function Step(way)
    return function()
      -- from a number in between to the next round one
      local at = BN.opt[one[1]] / one.step

      BN.opt[one[1]] = BN.Clamp((way > 0 and math.floor(at) + 1 or math.ceil(at) - 1) * one.step, one.low, one.high)

      if one[1] == "scale" then
        BN.LayoutPointer()
      elseif string.sub(one[1], 1, 4) == "over" then
        BN.Over.Look()
      end
    end
  end

  local less = UI.Button(frame, "-", x + width - 86, y, 18, Step(-1), "quiet", 18)
  local text = UI.Line(frame, "GameFontHighlightSmall", x + width - 67, y - 4, 46, "CENTER")
  local more = UI.Button(frame, "+", x + width - 20, y, 18, Step(1), "quiet", 18)

  if one[3] then
    UI.Tip(less, one[2], one[3])
    UI.Tip(more, one[2], one[3])
  end

  steps[one[1]] = { text, one.look }
end

local function Column(frame, list, x, y, width)
  for index, one in ipairs(list) do
    if type(one) == "string" then
      y = y - (index > 1 and 3 or 0)
      UI.Line(frame, "GameFontNormal", x, y, width):SetText(one)
      y = y - 17
    elseif one.step then
      Number(frame, one, x, y, width)
      y = y - 20
    elseif one[1] == "home" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 116):SetText("Its place")
      parts.home = UI.Button(frame, "", x + width - 112, y, 110, NextHome, "quiet", 18)
      UI.Tip(parts.home, "Spirit Healer for the teleport", "Where it brings you for the next contract. Kharanos has an inn right next to him, and in an inn you can change your Torment. Click for another "
        .. "one. When you don't have that waystone it's the next one of them that you have.")
      y = y - 20
    else
      local tick = UI.Tick(frame, one[2], x, y, width, function(on)
        if not one[5] then
          BN.opt[one[1]] = on
        end

        if one[4] then
          one[4](on)
        end
      end)

      if one[3] then
        UI.Tip(tick, one[2], one[3])
      end

      ticks[#ticks + 1] = { tick, one[5] or function() return BN.opt[one[1]] end }
      y = y - 18
    end
  end

  return y
end

-- who points: { name, words, tip, how big he is on his little picture, how far below its top the point is that he turns around }
local GUIDES = {
  { "mini", "Mini Moophisto", "The whole Moophisto as a small figure. He turns all the way around and points at the place, and the ring on the ground shows it to the degree.", 16, 41 },
  { "head", "Head and arm", "His head on the pointer, with his arm that turns around it.", 82, 32 },
  { "hand", "Only the arm", "His hand with its forearm, and nothing else.", 56, 32 },
  { "horns", "Arrow with horns", "No Moophisto, only an arrow with his horns on it. When something is done there's a green tick. /bull arrow switches between it and Moophisto.", 54, 32 },
  { "arrow", "Plain arrow", "Nothing but an arrow. When something is done there's a green tick.", 46, 32 },
}

local function Guides(frame, x, y)
  local tiles = {}

  for index, one in ipairs(GUIDES) do
    local tile = CreateFrame("Button", nil, frame)

    tile:SetPoint("TOPLEFT", x + (index - 1) * 64, y)
    tile:SetWidth(61)
    tile:SetHeight(90)
    tile.back = UI.Fill(tile, 0.12, 0.09, 0.16, 1)
    tile.edge = UI.Edge(tile, 0.4)
    -- two lines each, so that five of them fit next to each other
    tile.words = UI.Label(tile, "GameFontHighlightSmall", 1, -63, 59)
    tile.words:SetHeight(26)
    tile.words:SetJustifyH("CENTER")
    tile.words:SetText(one[2])

    local figure = UI.Figure(tile)

    figure:SetPoint("CENTER", tile, "TOPLEFT", 30, -one[5])
    figure:SetFrameLevel(tile:GetFrameLevel() + 1)
    figure:Wear(one[1], one[4])

    local since = 0

    tile:SetScript("OnUpdate", function(_, elapsed)
      since = since + elapsed

      -- once around, and then a thumb up
      if since > 0.03 then
        local now = GetTime()
        local past = (now + index * 1.3) % 9

        if past < 1.6 then
          figure:Thumb(past, now)
        else
          figure:Point((past - 1.6) / 7.4 * 2 * math.pi, now, since)
        end

        since = 0
      end
    end)
    tile:SetScript("OnClick", function()
      PlaySound("igMainMenuOptionCheckBoxOn")
      BN.opt.guide = one[1]
      BN.LayoutPointer()
      BN.Changed()
    end)
    UI.Tip(tile, one[2], one[3])
    tiles[one[1]] = tile
  end

  return tiles
end

local VIEWS = { { "self", "What it does for you", 160 }, { "look", "What you see", 120 } }
local view = "self"
function page.build(frame)
  parts.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value) view = value BN.Changed() end, 22, true)

  for index, name in ipairs({ "self", "look" }) do
    local part = CreateFrame("Frame", nil, frame)

    part:SetPoint("TOPLEFT", 0, -28)
    part:SetWidth(BN.WIDE)
    part:SetHeight(BN.HIGH - 28)
    parts[name] = part

    local list = index == 1 and SELF or LOOK
    local low = Column(part, list[1], 4, 0, 316)
    local y = Column(part, list[2], 344, 0, 304) - 4

    if index == 2 then
      UI.Line(part, "GameFontNormal", 4, low - 3, 316):SetText("Who points: Moophisto, or only an arrow")
      parts.guides = Guides(part, 2, low - 21)
      low = low - 119
      UI.Line(part, "GameFontNormal", 4, low, 70):SetText("Language")
      UI.Line(part, "GameFontHighlightSmall", 78, low - 1, 242):SetText("American made, in plain English")
      parts.tongues = BN.LanguageChoice(part, 4, low - 17)

      local foot = UI.Label(part, "GameFontHighlightSmall", 4, low - 45, 316)

      foot:SetText(format("%s %s, the all-in-one addon for Project Ebonhold. /bull help shows all commands.", BN.TITLE, (BN.VERSION or "") .. (BN.BETA and " " .. BN.BETA or "")))
      foot:SetTextColor(0.6, 0.55, 0.62)
      foot:SetHeight(26)

      UI.Button(part, "Pointer to the middle", 344, y, 114, function() BN.ResetPointer() end, "quiet", 22)
      UI.Button(part, "How it works", 461, y, 80, function() BN.ShowGuide() end, "quiet", 22)
      parts.hidden = UI.Button(part, "Hidden channels", 544, y, 103, function() BN.ToggleDebug() end, "quiet", 22)
      UI.Tip(parts.hidden, "Hidden channels", "Shows what addons say to each other in channels that your chat doesn't show. /moo debug does the same.")

      local note = UI.Label(part, "GameFontHighlightSmall", 344, y - 28, 302)

      note:SetText(BN.RULES)
      note:SetTextColor(0.75, 0.7, 0.77)
    end
  end
end

-- more: which half of it
function page.show(more)
  view = (more == "look" or more == "self") and more or view
end

function page.refresh()
  parts.views:Refresh()
  parts.tongues:Refresh()
  UI.Show(parts.self, view == "self")
  UI.Show(parts.look, view == "look")
  parts.home:Words(HomeWord())

  for name, tile in pairs(parts.guides) do
    local on = name == BN.opt.guide

    tile.back:SetTexture(on and 0.27 or 0.12, on and 0.19 or 0.09, on and 0.33 or 0.16, 1)
    tile.words:SetTextColor(on and 1 or 0.9, on and 0.87 or 0.84, on and 0.6 or 0.86)
  end

  for _, one in ipairs(ticks) do
    one[1]:Set(one[2]())
  end

  for name, one in pairs(steps) do
    one[1]:SetText(format(one[2], BN.opt[name]))
  end

  BN.HeadLine("Settings")
end

BN.Page(page)
