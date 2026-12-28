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
  { "claim", "Turn in every finished one, whatever is on", "As soon as a call board is close, or anywhere with the Toolbelt's, during a fight, too. Only what takes things out of your bags is announced before, with a No." },
  { "again", "Take them again until their tally is full", "2 of 7 means that it can be done five more times." },
  { "outgrown", "Not those that pay less than", "The call board's contracts for lower levels than yours pay only a part of their ashes. This leaves out those that pay less than so much.", low = 0, high = 100, step = 10, look = "%d%%" },
  { "dungeons", "Take daily and weekly dungeon contracts", "With a call board in your Toolbelt: once you're inside the dungeon that they're for. Without one: as soon as a call board is close. Those for the dungeon "
    .. "finder, too. Ten places in your quest log stay free. One that you've left a dungeon with is only taken again when you go there once more, or tomorrow." },
  { "raids", "Take daily and weekly raid contracts", "At level 80, as soon as a call board is close, or anywhere with the Toolbelt's, eight at most. A No counts for good." },
  { "once", "Ask me about those that work once per account", "Torment contracts and others can be done once for your whole account, whichever character does it. So they're never taken by themselves. It asks when "
    .. "you're where they can be done." },
  "By the Tomes",
  { "echoes", "Take Echoes for me", "Only with a build that you follow. It takes them at once, the chat says which one and why, and Ebonhold's window for it stays away. Without this the pointer only says which one to pick." },
  { "grace", "Seconds to say no", "0: each Echo is taken at once. With more seconds the bar says first which one it's going to be, with a No.", low = 0, high = 10, step = 1, look = "%d s" },
  { "banish", "Banish what my build doesn't want", "A banish takes an Echo out of this life and puts another card in its place. What's on your never list goes first. As long as something of your build is missing, others go that it doesn't "
    .. "want, so that the right ones come sooner." },
  { "special", "Ask me about special choices", "Your specialization at level 10, an Echo from your memory that isn't on your list, and three that are all on your never list. Without this your build decides those, too: it takes the "
    .. "specialization that it plays, and looks at three others instead of the one from your memory as long as something is missing." },
  { "tomes", "At level 1: tomes off that my build doesn't want", "Ebonhold lets you switch learned tomes on and off while you're level 1. Echoes whose tome is off never come up, so the right ones come more often. It says what it switches eight "
    .. "seconds before, with a No." },
  { "keep", "Rerolls that stay for later", low = 0, high = 30, step = 1, look = "%d" },
  { "talents", "Learn talents for me", "Only with a build that you follow. It says where the points go a few seconds before, with a No. Without this the pointer has a button for it." },
}, {
  "Moovelong",
  { "travel", "Teleport to the Spirit Healer when a contract is done", "Out of the finder's dungeon, too. You have two seconds for a No, or more with the slider below, and it waits while you walk, loot or fight." },
  { "home" },
  { "take", "Take the best contract at the Spirit Healer", "One at a time, the one that you've chosen on the page or the one with the highest bonus. As soon as the healer's window opens." },
  { "find", "Join the dungeon finder for a dungeon contract", "It joins, leaves the wrong ones and joins again until it's yours, each time with a No. Your only click is the game's own button Enter Dungeon." },
  { "findlevel", "Dungeon finder: on the Torment that I'm on", "The dungeon finder has a Torment of its own, and it stays on it until somebody changes it. With this tick it follows yours, up to Torment XXX, which is as far as it goes. "
    .. "If you pick another one in the finder yourself, that one counts until you switch yours." },
  { "pause", "Seconds to say no", low = 1, high = 10, step = 1, look = "%d s" },
  { "boardtoo", "Take the call board's contracts for a dungeon", "Daily and weekly ones for the dungeon of your contract, and those about the dungeon finder. With a call board in your Toolbelt it does that once you're inside." },
  { "giveup", "Give them up when I leave it", "What the call board wants from a dungeon and isn't done when you leave it goes back to the board, however far it was. When this addon takes you out it does that first. When you leave by yourself you have a few seconds for a No, and that one counts for good." },
  { "quests", "Take and turn in the guide's quests", "Only the guide's own quests, and only while Moovelong is on. As soon as you talk to their people." },
  { "ward", "Show a button for Last Resort while it isn't on me", "Next to the pointer, and only if you have that skill and a bonus or a contract to lose. When something would kill you, it takes you out instead, so the bonus stays." },
  { "outdoors", "At level 80: creatures out in the world first", "That's quicker than dungeons, and nothing there is heroic. Without the tick it's always the highest bonus, like on the way up." },
  "Later on",
  { "swap", "Offer to swap Echoes with orbs", "At level 80, when you have three Orbs of Lost Memories or more and Echoes that aren't in your build, it asks. No orb is spent without your Yes. Then it "
    .. "forgets them one after the other and takes what your build wants out of the new choices, not in a fight or a dungeon. By the Tomes has more under Swap: what you want to keep, and how many "
    .. "orbs stay.", function(on) BN.Swap.Switch(on) end },
  { "locks", "Lock the important Echoes for my next life", "Ebonhold has up to six places that keep an Echo when a life ends, one more for each milestone of Soul Ashes. This fills them for you: first with what the player of your build keeps, "
    .. "then with what most players of your class keep, and when you have none of those with the best of the rest. It asks before it unlocks anything that you've locked yourself." },
  { "tree", "Buy the next steps of my skill tree for me", "It says what it buys five seconds before, with a No. What's bought can never be taken back.", function(on) BN.Tree.Switch(on) end, function() return BN.Tree.Buys() end },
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
} }
local ROOMS = { {
  "The windows",
  { "winsize", "Size of all windows", "For all of them that you haven't given a size of their own. Every window has a corner at its lower right: pull at it, and that one gets bigger or smaller. A right-click on the corner brings this size back.", low = 50,
    high = 200, step = 10, look = "%d%%" },
  { "barsize", "Size of the two small bars", "The one with the modules, and the Toolbelt's.", low = 50, high = 200, step = 10, look = "%d%%" },
  { "overview", "All modules in one window", "With the menu at its left. Without the tick every module has a simple window of its own, and several can be open at once. The button \"All modules\" in each window does the same.",
    function(on) BN.SetOverview(on) end, function() return BN.opt.overview end },
  { "modules", "Bar with all modules", "A tab for every module, right on the screen. It folds up and can be dragged anywhere. /bull modules does the same." },
  { "ways" },
  { "button", "Button at the minimap", "A click opens the window, a right-click hides the pointer or brings it back.", function() BN.LayoutButton() end },
  { "bell", "Messages from Moophisto", "When he has something to say to everybody who plays with this addon, a small note comes up at the top of the screen, never during a fight, and it goes away by itself. "
    .. "/bull bell shows the last ones again." },
  { "got", "Show me each Echo of my build that I get", "A small popup says what it is, how many of it you have, and how far the build is. It goes away by itself. Drag it where you want to have it." },
}, {
  "In place of other windows",
  { "ownprestige", "Prestige: what it brings, and what to do before", "When you open Ebonhold's page for the prestige, the one of this addon comes instead. A button on it leads to Ebonhold's own one." },
  { "ownechoes", "Echoes: all of them with their buttons", "When you open Ebonhold's window for Echoes, the one of this addon comes instead. A button on it leads to Ebonhold's own one, for the loadouts." },
  { "ownash", "Ash tree: the map with numbers", "When you open Ebonhold's skill tree, the map of this addon comes instead. A button on it leads to Ebonhold's own one." },
  { "ownmog", "Moomog: the looks of your gear", "When you open Ebonhold's page for transmogrification, the one of this addon comes instead. A button on it leads to Ebonhold's own one." },
  { "ownanvil", "Affix forge: a piece, an affix, one click", "When you use an Enchanted Anvil, or the portable one, the affix forge of this addon opens instead of Ebonhold's window. A button on it leads to that one." },
  { "ownfriends", "Friends and guild: what each of them plays", "When you open the game's window for friends or guild, the one of this addon comes instead. A button on it leads to the game's own one, for channels and raids." },
  { "ownvendor", "Vendors: everything in one list, with a search", "When you talk to a vendor, the window of this addon opens instead of the game's one: what he sells, your bags with their worth, what your rules sell, and repairs. A button on it leads to the game's own one." },
  { "belt", "Page Toolbelt instead of Ebonhold's windows", "The Toolbelt's button at the bottom of the screen opens this addon's page for the vendor's rules and for Scavenger's Eye." },
  "Tooltips, and other players",
  { "tips", "Show in tooltips what your build wants of an item" },
  { "meet", "Players' tooltips say who has this addon, too", "When your mouse is over somebody who plays with Bull Necessities by Moophisto right now, the game's tooltip has a line for it." },
  { "setup", "Share what I play, and see what others play", "Players with this addon pass on what they play at level 80: Echoes, talents, affixes, gear, enchants, gems, stats, prestige and skill tree. They pass on the talents that they've heard of others, too. That's what the builds here learn from. Without the tick nothing goes out, and nothing comes in." },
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
      elseif one[1] == "winsize" then
        MooSize.Refresh()
      elseif one[1] == "barsize" then
        BN.LayoutStrips()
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
    elseif one[1] == "ways" then
      UI.Line(frame, "GameFontHighlightSmall", x + IN, y - 4, width - IN - 220):SetText("Unfold")

      for index, way in ipairs({ "modway", "barway" }) do
        parts[way] = UI.Button(frame, "", x + width - 222 + (index - 1) * 112, y, 110, function() BN.TurnStrip(way) end, "quiet", 18)
        UI.Tip(parts[way], way == "modway" and "Bar with all modules" or "Bar with the tools of the Toolbelt",
          "Where its tabs unfold: right, down, left or up. Click for the next one. A right-click on the picture at the bar does the same.")
      end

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

local VIEWS = { { "self", "What it does for you", 160 }, { "look", "Pointer and map", 130 }, { "rooms", "Windows", 100 } }
local LISTS = { self = SELF, look = LOOK, rooms = ROOMS }
local view = "self"

function page.build(frame)
  parts.views = UI.Choice(frame, 0, 0, VIEWS, function() return view end, function(value) view = value BN.Changed() end, 22, true)

  for name, list in pairs(LISTS) do
    local part = CreateFrame("Frame", nil, frame)

    part:SetPoint("TOPLEFT", 0, -28)
    part:SetWidth(BN.WIDE)
    part:SetHeight(BN.HIGH - 28)
    parts[name] = part

    local low = Column(part, list[1], 4, 0, 316)
    local y = Column(part, list[2], 344, 0, 304) - 4

    if name == "self" then
      local note = UI.Label(part, "GameFontHighlightSmall", 344, y - 4, 302)

      note:SetText(BN.RULES)
      note:SetTextColor(0.75, 0.7, 0.77)
    elseif name == "look" then
      UI.Line(part, "GameFontNormal", 4, low - 6, 316):SetText("Who points: Moophisto, or only an arrow")
      parts.guides = Guides(part, 2, low - 25)
      UI.Button(part, "Pointer to the middle", 2, low - 124, 130, function() BN.ResetPointer() end, "quiet", 22)
    else
      low = low - 8
      UI.Line(part, "GameFontNormal", 4, low, 70):SetText("Language")
      UI.Line(part, "GameFontHighlightSmall", 78, low - 1, 242):SetText("American made, in plain English")
      parts.tongues = BN.LanguageChoice(part, 4, low - 17)

      local foot = UI.Label(part, "GameFontHighlightSmall", 4, low - 52, 316)

      foot:SetText(format("%s %s, the all-in-one addon for Project Ebonhold. /bull help shows all commands.", BN.TITLE, (BN.VERSION or "") .. (BN.BETA and " " .. BN.BETA or "")))
      foot:SetTextColor(0.6, 0.55, 0.62)
      foot:SetHeight(26)

      y = y - 8
      UI.Line(part, "GameFontNormal", 344, y, 304):SetText("Help")
      UI.Button(part, "How it works", 344, y - 18, 96, function() BN.ShowGuide() end, "quiet", 22)
      UI.Button(part, "Walkthroughs", 444, y - 18, 96, function() BN.Tour:Menu(BN.LastPage()) end, "quiet", 22)
      parts.hidden = UI.Button(part, "Hidden channels", 544, y - 18, 103, function() BN.ToggleDebug() end, "quiet", 22)
      UI.Tip(parts.hidden, "Hidden channels", "Shows what addons say to each other in channels that your chat doesn't show. /moo debug does the same.")
    end
  end
end

-- more: which half of it
function page.show(more)
  view = LISTS[more or ""] and more or view
end

function page.refresh()
  parts.views:Refresh()
  parts.tongues:Refresh()

  for name in pairs(LISTS) do
    UI.Show(parts[name], view == name)
  end

  parts.home:Words(HomeWord())
  parts.modway:Words(BN.Speak("Modules: %s", BN.WayWord("modway")))
  parts.barway:Words(BN.Speak("Tools: %s", BN.WayWord("barway")))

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

-- what a walkthrough can point at
page.parts = function() return { views = parts.views } end

BN.Page(page)
